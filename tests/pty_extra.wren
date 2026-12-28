#!/usr/bin/env wren
// Undo, yank, vi, zmiana rozmiaru, uzupełnianie z plików, git w tle, dwie sesje.
// Użycie: wren tests/pty_extra.wren ./cache/build/release/hsh
import "std/sys" for Sys
import "std/fs" for Fs
import "std/path" for Path
import "std/args" for Args
import "std/shell" for Shell
import "os" for Process
import "./pty" for Pty, Checker

var hsh = Path.resolve(Args.argv.count > 0 ? Args.argv[0] : "build/hsh")
var root = Path.dirname(Path.dirname(Path.resolve(Process.allArguments[1])))
var home = Fs.tempDir()
Fs.write(Path.join(home, ".hsh_history.rich"), "100\techo stara-historia\n")
var repo = Path.join(home, "repo")
Fs.mkdirp(repo)

var git = Fn.new {|args|
  var r = Sys.run(["git", "-C", repo] + args, 0, true, false)
  if (r[0] != 0) Fiber.abort("git %(args.join(" ")) zakończył się kodem %(r[0])")
}
git.call(["init", "-q", "-b", "glowna"])
git.call(["-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "--allow-empty", "-m", "x"])
git.call(["branch", "galaz-testowa"])

// wolny git: tylko `status` śpi 1,5 s
var slow = Path.join(home, "slow")
Fs.mkdirp(slow)
var slowGit = Path.join(slow, "git")
Fs.write(slowGit, "#!/bin/sh\ncase \"$*\" in *status*) sleep 1.5;; esac\nexec " +
                  Shell.quote(Sys.which("git")) + " \"$@\"\n")
Fs.chmodX(slowGit)

var env = ["HSH_COMPLETIONS=" + Path.join(root, "completions")]
var c = Checker.new()
var pty = Pty.spawn(hsh, home, env)
pty.read(2.0)

c.check("migracja starej historii", pty, "history\r", "stara-historia")
c.check("undo (Ctrl-_)", pty, "echo abc def\x1f\r", "\\nabc\\n")
c.check("Ctrl-W i Ctrl-Y", pty, "echo jeden dwa\x17\x17\x19 koniec\r", "\\njeden dwa koniec\\n")
c.check("Ctrl-K i Ctrl-Y", pty, "echo XY\x1b[D\x1b[D\x0b\x19\x19\r", "\\nXYXY\\n")
c.check("set -o vi", pty, "set -o vi\r", ".")
c.check("vi: ESC 0 w cw", pty, "echo zle slowo\x1b0wcwdobre\x1b\r", "\\ndobre slowo\\n")
c.check("vi: dd i nowa linia", pty, "smieci\x1bddiecho po-dd\r", "\\npo-dd\\n")
c.check("vi: x oraz u", pty, "echo qwe\x1bxu\r", "\\nqwe\\n")
c.check("set -o emacs", pty, "set -o emacs\r", ".")
c.check("Tab z opisami", pty, "git \t\t", "checkout\\s+.*przełącz gałąź", 1.0)
c.check("  ...anulowanie", pty, "\x03", "\\^C")
c.check("Tab: gałąź z polecenia w pliku", pty, "cd repo\rgit checkout gal\t", "galaz-testowa", 1.5)
c.check("  ...czyszczenie", pty, "\x03", ".")
var long = "echo " + "a" * 100
c.check("długa linia", pty, long, "aaaa")
pty.resize(24, 40)
c.check("przerysowanie po zmianie rozmiaru", pty, "", "echo a{20}")
c.check("  ...linia cała", pty, "\r", "\\na{40}")

var pty2 = Pty.spawn(hsh, home, env)
pty2.read(2.0)
for (step in [[pty, "echo z-pierwszej\r"], [pty2, "echo z-drugiej\r"], [pty, "echo znow-pierwsza\r"],
              [pty, "exit\r"], [pty2, "exit\r"]]) {
  step[0].send(step[1])
  step[0].read(0.6)
}
pty.close()
pty2.close()
var hist = Fs.tryRead(Path.join(home, ".hsh_history")) || ""
var all = ["z-pierwszej", "z-drugiej", "znow-pierwsza", "stara-historia"].all {|x| hist.contains(x) }
c.report("dwie sesje nie nadpisują historii", all, hist)

var pty3 = Pty.spawn(hsh, home, env + ["PATH=" + slow + ":" + Sys.getenv("PATH", "")])
pty3.read(2.0)
c.check("wolny git nie blokuje promptu", pty3, "cd repo\r", "glowna…", 0.7)
c.check("  ...pisanie działa w trakcie", pty3, "echo w-trakcie", "w-trakcie", 0.3)
c.check("  ...prompt odświeża się sam", pty3, "", "glowna\\)", 2.0)
c.check("  ...z zachowaną linią", pty3, "\r", "\\nw-trakcie\\n")
pty3.send("exit\r")
pty3.read(0.6)
pty3.close()
Fs.removeAll(home)
c.done()
