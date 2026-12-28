#!/usr/bin/env wren
// Testy analizy i raportów błędów. Użycie: wren tests/diag.wren ./cache/build/release/hsh
import "std/sys" for Sys
import "std/fs" for Fs
import "std/path" for Path
import "std/args" for Args

class Diag {
  construct new(hsh, tmp) {
    _hsh = hsh
    _tmp = tmp
    _pass = 0
    _fail = 0
  }

  pass { _pass }
  fail { _fail }

  // [kod, stdout bez końcowych nowych linii]; stderr trafia do pliku err
  run_(args, timeout) {
    var argv = ["env", "-C", _tmp, "sh", "-c", "exec \"$@\" 2>err", "sh", _hsh] + args
    var r = Sys.run(argv, timeout, true, false)
    return [r[0], r[1].trimEnd("\n")]
  }

  stderr { Fs.tryRead(Path.join(_tmp, "err")) || "" }

  // nazwa, skrypt, oczekiwany kod, oczekiwany stdout, fragment stderr
  check(name, script, code, stdout, pattern) {
    Fs.write(Path.join(_tmp, "s.sh"), script + "\n")
    var r = run_(["s.sh"], 5)
    if (r[0] == code && r[1] == stdout && (pattern == "" || stderr.contains(pattern))) {
      _pass = _pass + 1
    } else {
      _fail = _fail + 1
      Sys.out("FAIL %(name) (kod %(r[0]), stdout: %(r[1]))\n" + stderr)
    }
  }

  // `hsh -n` tylko analizuje i ostrzega o break poza pętlą
  checkAnalyzeOnly() {
    Fs.write(Path.join(_tmp, "s.sh"), "echo A\nbreak\n")
    var r = run_(["-n", "s.sh"], 0)
    if (r[0] == 0 && r[1] == "" && stderr.contains("poza pętlą")) {
      _pass = _pass + 1
    } else {
      _fail = _fail + 1
      Sys.out("FAIL -n\n" + stderr)
    }
  }
}

Sys.setenv("LC_ALL", "C.UTF-8")
Sys.setenv("NO_COLOR", "1")
Sys.unsetenv("HSH_DIAG")
Sys.unsetenv("NIDUS_STYLE")

var hsh = Path.resolve(Args.argv.count > 0 ? Args.argv[0] : "build/hsh")
var tmp = Fs.tempDir()
var t = Diag.new(hsh, tmp)

t.check("brak fi", "echo A\nif true; then echo B", 2, "", "hsh::syntax")
t.check("cudzysłów", "echo A\necho \"x", 2, "", "niedomknięty")
t.check("błąd w $()", "echo A\nx=$(if true; then)", 2, "", "podstawieniu")
t.check("błąd w backtickach", "echo A\nx=`echo |`", 2, "", "podstawieniu")
t.check("poprawne", "echo \"$(echo '(') $((1+(2)))\"", 0, "( 3", "")
t.check("apostrofy", "echo '$(if'", 0, "$(if", "")
t.check("brak polecenia", "nie_ma_takiego_xyz", 127, "", "hsh::runtime")
t.check("set -u", "set -u\necho $BRAK", 1, "", "niezdefiniowana")
t.check("set -e", "set -e\nfalse\necho nie", 1, "", "set -e")
t.checkAnalyzeOnly()

Fs.removeAll(tmp)
Sys.out("pass=%(t.pass) fail=%(t.fail)\n")
Sys.exit(t.fail == 0 ? 0 : 1)
