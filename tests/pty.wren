import "std/sys" for Sys
import "std/shell" for Shell
import "std/fs" for Fs
import "std/path" for Path

class Pty {
  // [env] to lista "NAZWA=wartość" tylko dla hsh
  construct spawn(hsh, home, env) {
    _dir = Fs.tempDir()
    _offset = 0

    var vars = ""
    for (e in ["HOME=" + home, "TERM=xterm"] + env) vars = vars + " " + Shell.quote(e)

    // --default-signal: zadanie w tle dziedziczy ignorowane SIGINT/SIGQUIT,
    // przez co Ctrl-C nie działałby w sesji
    var inner = "stty echo; tty >" + Shell.quote(file_("tty")) +
                "; echo $$ >" + Shell.quote(file_("pid")) +
                "; cd " + Shell.quote(home) +
                " && exec env --default-signal=INT,QUIT" + vars + " " + Shell.quote(hsh)

    var launcher = "d=$1; mkfifo \"$d/fifo\" || exit 1; : >\"$d/in\"\n" +
                   "tail -s 0.05 -c +1 -f \"$d/in\" >\"$d/fifo\" & t=$!\n" +
                   "SHELL=/bin/sh script -qfec \"$2\" /dev/null <\"$d/fifo\" >\"$d/out\" 2>&1\n" +
                   "echo $? >\"$d/status\"; kill $t"
    Fs.write(file_("in"), "")
    Fs.write(file_("out"), "")
    _job = Sys.spawn(["sh", "-c", launcher, "sh", _dir, inner], file_("log"))
  }

  file_(name) { Path.join(_dir, name) }

  // dopisuje bajty na wejście terminala
  send(keys) {
    Sys.call(["sh", "-c", "printf '\%s' \"$1\" >>\"$2\"", "sh", keys, file_("in")])
  }

  // czeka [seconds] i zwraca nowe wyjście bez sekwencji ANSI i znaków \r
  read(seconds) {
    Sys.sleep(seconds)
    var all = Fs.tryRead(file_("out")) || ""
    var size = all.bytes.count
    if (size <= _offset) return ""
    var chunk = all[_offset..-1]
    _offset = size
    return Pty.stripAnsi(chunk)
  }

  resize(rows, cols) {
    var tty = Fs.read(file_("tty")).trim()
    Sys.call(["stty", "-F", tty, "rows", rows.toString, "cols", cols.toString])
  }

  // czeka na koniec sesji (najwyżej 5 s, potem SIGKILL) i zwraca kod wyjścia
  close() {
    var left = 100
    while (Sys.poll(_job) < 0 && left > 0) {
      Sys.sleep(0.05)
      left = left - 1
    }
    if (Sys.poll(_job) < 0) {
      var pid = Num.fromString((Fs.tryRead(file_("pid")) || "").trim())
      if (pid != null) Sys.kill(pid, "KILL")
      Sys.wait(_job)
    }
    var status = Num.fromString((Fs.tryRead(file_("status")) || "").trim())
    Fs.removeAll(_dir)
    return status
  }

  // usuwa ESC [ [0-9;?]* ' '? litera oraz \r
  static stripAnsi(text) {
    var bytes = text.bytes
    var n = bytes.count
    var out = []
    var i = 0
    while (i < n) {
      var b = bytes[i]
      if (b == 27 && i + 1 < n && bytes[i + 1] == 91) {
        var j = i + 2
        while (j < n && ((bytes[j] >= 48 && bytes[j] <= 57) || bytes[j] == 59 || bytes[j] == 63)) j = j + 1
        if (j < n && bytes[j] == 32) j = j + 1
        if (j < n && ((bytes[j] >= 65 && bytes[j] <= 90) || (bytes[j] >= 97 && bytes[j] <= 122))) {
          i = j + 1
          continue
        }
      }
      if (b != 13) out.add(String.fromByte(b))
      i = i + 1
    }
    return out.join("")
  }
}

class Checker {
  construct new() {
    _fails = 0
    _file = Fs.tempDir()
  }

  fails { _fails }

  matches_(text, pattern) {
    var path = Path.join(_file, "got")
    Fs.write(path, text)
    return Sys.call(["env", "LC_ALL=C.UTF-8", "grep", "-Pzq", "--", "(?s)" + pattern, path]) == 0
  }

  check(name, pty, keys, expect) { check(name, pty, keys, expect, 0.6) }

  check(name, pty, keys, expect, seconds) {
    if (keys != "") pty.send(keys)
    var got = pty.read(seconds)
    report(name, matches_(got, expect), Checker.tail_(got, 500))
  }

  report(name, ok, detail) {
    if (!ok) _fails = _fails + 1
    // Shell.q zapisuje nową linię jako "\" + LF; tu ma być jednoliniowo
    var shown = Shell.q(detail).replace("\\\n", "\\n")
    Sys.out(ok ? "ok   %(name)\n" : "FAIL %(name)  -> %(shown)\n")
  }

  // wypisuje podsumowanie, sprząta i kończy proces
  done() {
    Fs.removeAll(_file)
    Sys.out("FAIL: %(_fails)\n")
    Sys.exit(_fails == 0 ? 0 : 1)
  }

  static tail_(s, max) {
    var size = s.bytes.count
    if (size <= max) return s
    var from = size - max
    while (from < size && s.bytes[from] >= 128 && s.bytes[from] < 192) from = from + 1
    return from < size ? s[from..-1] : ""
  }
}
