#!/usr/bin/env wren
// Buduje prywatny, statyczny zsh dla hsh -> runtime/zsh-<arch>.tar.gz
// Potrzebne: git, gcc, make, autoconf, libncurses-dev (biblioteki statyczne).
import "os" for Process
import "std/sys" for Sys
import "std/fs" for Fs
import "std/path" for Path

var root = Path.dirname(Path.dirname(Path.resolve(Process.allArguments[1])))
var work = Path.join(root, "cache/zsh")
var src = Path.join(work, "src")
var arch = Sys.run(["uname", "-m"], 0, true, false)[1].trim()

var must = Fn.new {|argv|
  var code = Sys.call(argv)
  if (code != 0) {
    Sys.err("build-zsh: %(argv[0]) zakończył się kodem %(code)\n")
    Sys.exit(1)
  }
}

Fs.mkdirp(work)
Fs.mkdirp(Path.join(root, "runtime"))
if (!Fs.isDir(src)) {
  must.call(["git", "clone", "--depth", "1", "--branch", "zsh-5.9", "https://github.com/zsh-users/zsh.git", src])
}
Process.chdir(src)
if (!Fs.isFile("configure")) must.call(["./Util/preconfig"])

Sys.setenv("CFLAGS", "-O2 -std=gnu11")
Sys.setenv("LDFLAGS", "-static")
must.call(["./configure", "--prefix=/hsh-zsh", "--disable-dynamic", "--disable-gdbm", "--disable-pcre",
           "--disable-cap", "--enable-multibyte", "--with-term-lib=ncursesw tinfo",
           "--enable-fndir=/hsh-zsh/functions", "--disable-etcdir", "--disable-zshenv",
           "--disable-zprofile", "--disable-zlogin", "--disable-zshrc", "--disable-zlogout",
           "--with-tcsetpgrp"])

// moduły, których używają wtyczki, muszą być wkompilowane na stałe
var wanted = ["datetime", "stat", "system", "zpty", "zselect", "mathfunc", "regex", "langinfo", "terminfo",
              "termcap", "net/socket", "net/tcp", "files", "mapfile", "nearcolor", "zprof",
              "param/private", "parameter", "zutil"]
var lines = []
for (line in Fs.read("config.modules").split("\n")) {
  var words = line.split(" ")
  if (words[0].startsWith("name=zsh/") && wanted.contains(words[0][9..-1])) {
    for (i in 1...words.count) {
      if (words[i].startsWith("link=")) words[i] = "link=static"
    }
    line = words.join(" ")
  }
  lines.add(line)
}
Fs.write("config.modules", lines.join("\n"))

Sys.call(["sh", "-c", "make prep >/dev/null 2>&1"])
var jobs = Sys.run(["nproc"], 0, true, false)[1].trim()
must.call(["make", "-j" + jobs, "-C", "Src"])

var rt = Path.join(work, "rt")
var dest = Path.join(work, "dest")
Fs.removeAll(rt)
Fs.removeAll(dest)
must.call(["make", "install.fns", "DESTDIR=" + dest])
Fs.mkdirp(rt + "/bin")
Fs.mkdirp(rt + "/functions")
must.call(["cp", "Src/zsh", rt + "/bin/zsh"])
must.call(["strip", rt + "/bin/zsh"])
must.call(["cp", "-R", dest + "/hsh-zsh/functions/.", rt + "/functions/"])
must.call(["cp", "LICENCE", rt + "/"])
must.call(["tar", "-C", rt, "-czf", root + "/runtime/zsh-%(arch).tar.gz", "."])
Sys.out("gotowe: runtime/zsh-%(arch).tar.gz\n")
