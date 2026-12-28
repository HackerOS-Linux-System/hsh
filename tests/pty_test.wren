#!/usr/bin/env wren
// Testy trybu interaktywnego na prawdziwym pseudoterminalu.
// Użycie: wren tests/pty_test.wren ./cache/build/release/hsh
import "std/sys" for Sys
import "std/fs" for Fs
import "std/path" for Path
import "std/args" for Args
import "./pty" for Pty, Checker

var hsh = Path.resolve(Args.argv.count > 0 ? Args.argv[0] : "build/hsh")
var home = Fs.tempDir()
Fs.write(Path.join(home, "plik_testowy.txt"), "TRESC-PLIKU\n")

var c = Checker.new()
var pty = Pty.spawn(hsh, home, [])
pty.read(1.5)

c.check("echo", pty, "echo RA\"\"Z\r", "\\nRAZ\\n")
c.check("strzałka w lewo i wstawianie", pty, "echo ac\x1b[Db\r", "\\nabc\\n")
c.check("historia strzałką w górę", pty, "\x1b[A\r", "\\nabc\\n")
c.check("Ctrl-A / Ctrl-K", pty, "śmieci\x01\x0becho czysto\r", "\\nczysto\\n")
c.check("UTF-8 i backspace", pty, "echo zażółćX\x7f\r", "\\nzażółć\\n")
c.check("Tab: plik", pty, "cat plik_t\t\r", "TRESC-PLIKU")
c.check("Tab: komenda", pty, "hsh-vers\t\r", "hsh 0\\.9\\.0")
c.check("podpowiedź + strzałka w prawo", pty, "echo czy\x1b[C\r", "\\nczysto\\n")
c.check("Ctrl-R", pty, "\x12RA\r", "\\nRAZ\\n")
c.check("Ctrl-C czyści linię", pty, "sleep 99\x03", "\\^C")
c.check("po Ctrl-C działa", pty, "echo st=$?\r", "\\nst=130\\n")
c.check("Ctrl-C przerywa program", pty, "sleep 30\r", "sleep 30", 0.5)
c.check("  ...przerwany", pty, "\x03", ".", 0.8)
c.check("  ...status", pty, "echo st=$?\r", "\\nst=130\\n")
c.check("Ctrl-C przerywa pętlę", pty, "while true; do sleep 0.1; done\r", ".", 0.5)
c.check("  ...przerwana", pty, "\x03", ".", 0.8)
c.check("  ...shell żyje", pty, "echo zyje\r", "\\nzyje\\n")
c.check("Ctrl-Z zatrzymuje", pty, "sleep 5\r", ".", 0.5)
c.check("  ...Zatrzymany", pty, "\x1a", "Zatrzymany\\s+sleep 5", 0.8)
c.check("jobs", pty, "jobs\r", "\\[1\\]\\s+Zatrzymany")
c.check("bg", pty, "bg\r", "sleep 5 &")
c.check("fg", pty, "fg\r", "sleep 5", 0.5)
c.check("  ...Ctrl-C po fg", pty, "\x03", ".", 0.8)
c.check("linie kontynuacji", pty, "for i in 1 2; do\r", "> ")
c.check("  ...domknięcie", pty, "echo k$i\rdone\r", "k1\\nk2\\n", 1.0)
c.check("program pełnoekranowy ma terminal", pty, "test -t 0 && test -t 1 && echo JEST-TTY\r", "\\nJEST-TTY\\n")
var ed = Sys.which("vim") != null ? "vim" : (Sys.which("vi") != null ? "vi" : null)
if (ed != null) {
  c.check("vim startuje", pty, ed + " -u NONE nowy.txt\r", "nowy\\.txt", 1.5)
  c.check("  ...zapis i wyjście", pty, "iz-vima\x1b:wq\r", ".", 1.5)
  c.check("  ...plik zapisany", pty, "cat nowy.txt\r", "\\nz-vima\\n")
}
c.check("ostrzeżenie dla całej linii", pty, "curl -s http://127.0.0.1:1/x | sh\r", "(UWAGA|KRYTYCZNE)")
c.check("  ...odmowa anuluje", pty, "nie\r", "przerwano")
c.check("exit", pty, "exit 0\r", ".", 1.0)

Sys.out("kod wyjścia: %(pty.close())\n")
Fs.removeAll(home)
c.done()
