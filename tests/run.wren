#!/usr/bin/env wren
// Testy różnicowe: każdy przypadek w hsh i w bashu, porównanie stdout + kodu wyjścia.
// Użycie: wren tests/run.wren ./cache/build/release/hsh
import "os" for Process
import "std/sys" for Sys
import "std/fs" for Fs
import "std/path" for Path
import "std/args" for Args

// przypadki rozdziela pusta linia (jak `awk RS=""`)
var paragraphs = Fn.new {|text|
  var out = []
  var current = []
  for (line in text.split("\n") + [""]) {
    if (line != "") {
      current.add(line)
    } else if (!current.isEmpty) {
      out.add(current.join("\n") + "\n")
      current = []
    }
  }
  return out
}

Sys.setenv("LC_ALL", "C.UTF-8")
var hsh = Path.resolve(Args.argv.count > 0 ? Args.argv[0] : "build/hsh")
var dir = Path.dirname(Path.resolve(Process.allArguments[1]))

var cases = []
// pliki z przypadkami mogą mieć rozszerzenie .sh albo .wren
for (name in ["cases", "more", "compat", "new"]) {
  var file = Path.join(dir, name + ".sh")
  if (!Fs.isFile(file)) file = Path.join(dir, name + ".wren")
  if (!Fs.isFile(file)) {
    Sys.err("brak pliku z przypadkami: %(name)\n")
    Sys.exit(2)
  }
  cases = cases + paragraphs.call(Fs.read(file))
}

var tmp = Fs.tempDir()
var files = []
var n = 0
for (text in cases) {
  n = n + 1
  var num = n.toString
  while (num.count < 3) num = "0" + num
  var file = Path.join(tmp, num)
  Fs.write(file, text)
  files.add(file)
}

var pass = 0
var fail = 0
for (file in files) {
  var want = Sys.run(["env", "-C", tmp, "bash", file], 0, true, true)
  var got = Sys.run(["env", "-C", tmp, hsh, file], 5, true, true)
  var wantOut = want[1].trimEnd("\n")
  var gotOut = got[1].trimEnd("\n")
  if (wantOut == gotOut && want[0] == got[0]) {
    pass = pass + 1
  } else {
    fail = fail + 1
    Sys.out("FAIL:\n" + Fs.read(file))
    Sys.out("--- bash (%(want[0])): %(wantOut)\n")
    Sys.out("--- hsh (%(got[0])): %(gotOut)\n")
  }
}
Fs.removeAll(tmp)
Sys.out("pass=%(pass) fail=%(fail)\n")
Sys.exit(fail == 0 ? 0 : 1)
