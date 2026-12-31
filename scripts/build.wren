#!/usr/bin/env wren
// Buduje hsh, dokleja do binarki prywatny zsh (silnik wtyczek) i kopiuje wynik do bin/hsh.
// Zmienne: BIT (domyślnie `bit`).
import "os" for Process
import "std/sys" for Sys
import "std/fs" for Fs
import "std/path" for Path

var root = Path.dirname(Path.dirname(Path.resolve(Process.allArguments[1])))
Process.chdir(root)

var must = Fn.new {|argv|
  var code = Sys.call(argv)
  if (code != 0) {
    Sys.err("build: %(argv[0]) zakończył się kodem %(code)\n")
    Sys.exit(1)
  }
}

var arch = Sys.run(["uname", "-m"], 0, true, false)[1].trim()
var runtime = "runtime/zsh-%(arch).tar.gz"
if (!Fs.isFile(runtime)) must.call([Sys.selfExe(), "scripts/build-zsh.wren"])
must.call([Sys.selfExe(), "scripts/gen.wren"])

// bit nie wie o doklejonym archiwum: linkujemy od nowa
var out = "cache/build/release/hsh"
Fs.remove(out)
must.call([Sys.getenv("BIT", "bit"), "build", "--release"])

// koniec pliku: archiwum, 16 cyfr jego rozmiaru, znacznik (czyta to runtime.h#)
var size = Fs.size(runtime).toString
while (size.bytes.count < 16) size = "0" + size
must.call(["sh", "-c", "cat \"$2\" >>\"$1\" && printf '\%sHSHZSHRT' \"$3\" >>\"$1\"", "sh", out, runtime, size])

Fs.mkdirp("bin")
must.call(["cp", out, "bin/hsh"])
Sys.out("gotowe: bin/hsh\n")
