#!/usr/bin/env wren
// Testy funkcji, których bash nie ma albo robi inaczej: flagi, .hk, historia, z, hsh-store.
// Użycie: wren tests/features.wren ./bin/hsh
// Wtyczki zsh są sprawdzane, gdy w PATH jest git (zsh bierze z binarki). Sieć nie jest potrzebna.
import "std/sys" for Sys
import "std/fs" for Fs
import "std/path" for Path
import "std/args" for Args
import "./pty" for Pty

class Features {
  construct new(hsh, top) {
    _hsh = hsh
    _top = top
    _pass = 0
    _fail = 0
  }

  fail { _fail }
  pass { _pass }

  check(name, ok) { check(name, ok, "") }

  check(name, ok, got) {
    if (ok) {
      _pass = _pass + 1
    } else {
      _fail = _fail + 1
      Sys.out("FAIL: %(name)\n%(got)\n")
    }
  }

  // [kod, stdout i stderr razem]
  run(home, args) { run(home, args, "", "hsh") }

  run(home, args, stdin, argv0) {
    var script = "home=$1; input=$2; name=$3; hsh=$4; shift 4; cd \"$home\" && " +
                 "printf '\%s' \"$input\" | HOME=\"$home\" TERM=xterm USER=tester " +
                 "bash -c 'n=$1; h=$2; shift 2; exec -a \"$n\" \"$h\" \"$@\"' bash \"$name\" \"$hsh\" \"$@\" 2>&1"
    return Sys.run(["sh", "-c", script, "sh", home, stdin, argv0, _hsh] + args, 60, true, false)
  }

  out(home, args) { run(home, args)[1] }

  // sesja w pseudoterminalu: wysyła kolejne wpisy i oddaje całe wyjście
  session(home, keys) { session(home, keys, 0.7) }

  session(home, keys, wait) {
    var pty = Pty.spawn(_hsh, home, ["USER=tester"])
    var all = pty.read(1)
    pty.resize(30, 100)
    all = all + pty.read(1)
    for (k in keys) {
      pty.send(k)
      all = all + pty.read(wait)
    }
    pty.send("\x15exit\r")
    all = all + pty.read(0.5)
    pty.close()
    return all
  }

  write(path, text) {
    Fs.mkdirp(Path.dirname(path))
    Fs.write(path, text)
  }

  repo(path, files) {
    for (f in files) write(path + "/" + f.key, f.value)
    var git = ["git", "-C", path, "-c", "user.email=t@t", "-c", "user.name=t"]
    for (args in [["init", "-q"], ["add", "-A"], ["commit", "-q", "-m", "x"]]) {
      if (Sys.call(git + args) != 0) Fiber.abort("git: nie udało się przygotować " + path)
    }
  }

  lines_(text) { text.trimEnd("\n").split("\n") }

  startup(home) {
    write(home + "/.hshrc", "! test\n[shell]\n-> autocd => true\n[aliases]\n-> hi => echo czesc\n" +
          "[env]\n-> GREETING => witaj ${env:USER}\n[scripts]\n-> script1 => echo apt update\n" +
          "-> dwa => [\"echo raz\", \"echo dwa $1\"]\n[hooks]\n-> chpwd => echo CHPWD $PWD\n")
    write(home + "/.profile", "export Z=z_profilu\n")

    var o = out(home, ["-ic", "hi; echo \"$GREETING\"; script1; dwa trzy"])
    check(".hk: aliasy, env, skrypty", o.startsWith("czesc\nwitaj tester\napt update\nraz\ndwa trzy"), o)
    o = out(home, ["-lc", "echo $Z"])
    check("-lc czyta ~/.profile", o.trim() == "z_profilu", o)
    o = run(home, ["-c", "echo $Z"], "", "-hsh")[1]
    check("argv0 z minusem = login", o.trim() == "z_profilu", o)
    o = out(home, ["--noprofile", "-lc", "echo [$Z]"])
    check("--noprofile", o.trim() == "[]", o)
    var r = run(home, ["-ec", "false; echo NIE"])
    check("-ec", r[0] == 1 && !r[1].contains("\nNIE"), r[1])
    o = run(home, ["-s", "a1"], "echo $1\n", "hsh")[1]
    check("-s", o.trim() == "a1", o)
    o = out(home, ["-ic", "alias nowy 2>/dev/null; printf '[aliases]\\n-> nowy => echo n\\n' >> ~/.hshrc; hsh-reload; alias nowy"])
    check("hsh-reload", o.contains("nowy") && o.contains("echo n"), o)

    var old = _top + "/old"
    write(old + "/.hshrc", "[aliases]\ngs = \"git status\"  # komentarz\n")
    o = out(old, ["-ic", "alias gs"])
    check("migracja INI -> .hk", o.contains("git status") && Fs.read(old + "/.hshrc").contains("-> gs => git status") &&
          Fs.isFile(old + "/.hshrc.ini.bak"), o)

    var custom = _top + "/custom"
    write(custom + "/.hshrc", "[prompt]\n-> format => P<{basename}|{symbol}>\n")
    o = session(custom, ["echo dziala\r"])
    check("własny [prompt] format", o.contains("P<") && o.contains("\ndziala\n") && !o.contains("fatal:"), o)
  }

  interactive(home) {
    Fs.mkdirp(home + "/proj/alpha")
    var keys = ["export API_TOKEN=abcd1234secret", "  echo ze_spacja", "compass=north", "echo pierwsze", "echo !$",
                "cd proj/alpha", "cd", "z alp", "pwd", "cd", "proj", "pwd"]
    var o = session(home, keys.map {|k| k + "\r" }.toList)
    var hist = Fs.tryRead(home + "/.hsh_history") || ""
    var audit = Fs.tryRead(home + "/.hsh-audit.log") || ""
    var both = hist + audit
    check("sekret poza historią i logiem", !both.contains("abcd1234secret") && hist.contains("API_TOKEN=[REDACTED]"), hist)
    check("spacja na początku = poza historią", !both.contains("ze_spacja"), hist)
    check("compass to nie hasło", hist.contains("compass=north"), hist)
    check("!$", hist.split("echo pierwsze").count >= 3, hist)
    check("z i hook chpwd", o.contains("CHPWD %(home)/proj/alpha") && o.contains("\n%(home)/proj/alpha\n"), o)
    check("autocd", o.contains("\n%(home)/proj\n"), o)
    for (f in [".hsh_history", ".hsh-audit.log"]) {
      var mode = Sys.fileMode(home + "/" + f)
      check("%(f) tylko dla właściciela", mode >= 0 && mode % 64 == 0, "tryb %(mode)")
    }
  }

  plugins(home) {
    repo(_top + "/index", {"README.md": "## Plugins\n\n- [demo](https://github.com/x/demo) - [Opis](https://x) dema.\n" +
                                        "## Themes\n\n- [mono](https://github.com/x/mono) - Motyw.\n"})
    repo(_top + "/demo", {"demo.plugin.zsh": "alias dm='echo z-wtyczki'\nexport DEMO_VAR=1\n" +
                                             "function demo_cd() { cd /usr && export DEMO_BACK=$1 }\n" +
                                             "function _ukryta() { }\nfunction w() { }\nzle -N w\n"})
    repo(_top + "/mono", {"mono.zsh-theme": "PROMPT='MOTYW \%~ > '\n"})

    var o = out(home, ["-c", "HSH_PLUGIN_INDEX=file://%(_top)/index; hsh-store refresh; hsh-store search dema"])
    check("indeks i szukanie", o.contains("2 pozycji") && o.contains("demo\tplugin"), o)
    o = out(home, ["-c", "hsh-store install file://%(_top)/demo"])
    check("instalacja wtyczki", o.contains("aliasy: 1") && o.contains("ZLE"), o)
    o = out(home, ["-ic", "dm; echo $DEMO_VAR; demo_cd wrocilo; pwd; echo $DEMO_BACK; type _ukryta"])
    var got = lines_(o).where {|x| !x.startsWith("CHPWD") }.take(4).toList
    check("alias, zmienna, funkcja zsh z powrotem katalogu", got.join("|") == "z-wtyczki|1|/usr|wrocilo", o)
    o = out(home, ["-c", "hsh-store install file://%(_top)/mono theme; hsh-store theme mono; hsh-store list"])
    check("motyw", o.contains("aktywny motyw"), o)
    o = session(home, ["true\r"], 1)
    check("prompt z motywu zsh", o.contains("MOTYW ~ >"), o)
    o = session(home, ["hsh-store\r", "/", "dem", "\r", "q", "echo po-tui\r"], 1)
    check("pełnoekranowe TUI", o.contains("Wtyczki") && o.contains("demo") && o.contains("\npo-tui"), o)
    if (!o.contains("\npo-tui")) {
      Sys.call(["cp", "/tmp/work/raw", "/tmp/work/raw.fail"])
      Sys.call(["cp", "/tmp/work/raw.in", "/tmp/work/raw.in.fail"])
    }
    o = out(home, ["-c", "hsh-store theme off; hsh-store disable demo; hsh-store remove demo; hsh-store list"])
    check("wyłączanie i usuwanie", !o.contains("demo\t") && !Fs.isDir(home + "/.hackeros/hsh/plugins/repos/local__demo"), o)
  }
}

for (name in ["HSH_DEPTH", "HSH_PLUGIN_INDEX", "HSH_ZSH_RUNTIME", "HSH_RUNTIME_DIR", "HSH_DIAG"]) Sys.unsetenv(name)
var hsh = Path.resolve(Args.argv.count > 0 ? Args.argv[0] : "bin/hsh")
var top = Fs.realpath(Fs.tempDir())
var t = Features.new(hsh, top)
var home = top + "/home"
Fs.mkdirp(home)
t.startup(home)
t.interactive(home)
if (Sys.which("git") != null) {
  t.plugins(home)
} else {
  Sys.out("pominięto testy wtyczek: brak git\n")
}
Fs.removeAll(top)
Sys.out("pass=%(t.pass) fail=%(t.fail)\n")
Sys.exit(t.fail == 0 ? 0 : 1)
