#!/usr/bin/env python3
"""Testy trybu interaktywnego na prawdziwym pseudoterminalu.
Użycie: python3 tests/pty_test.py ./build/hsh"""
import os, pty, re, select, shutil, sys, tempfile, time

HSH = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "build/hsh")
home = tempfile.mkdtemp()
open(os.path.join(home, "plik_testowy.txt"), "w").write("TRESC-PLIKU\n")

pid, fd = pty.fork()
if pid == 0:
    os.chdir(home)
    os.environ.update(HOME=home, TERM="xterm")
    os.execv(HSH, ["hsh"])

def read(t=0.6):
    out, end = b"", time.time() + t
    while time.time() < end:
        if select.select([fd], [], [], 0.05)[0]:
            try:
                chunk = os.read(fd, 4096)
            except OSError:
                break
            if not chunk:
                break
            out += chunk
    return re.sub(r"\x1b\[[0-9;?]*[A-Za-z]|\r", "", out.decode("utf-8", "replace"))

fails = 0
def check(name, keys, expect, t=0.6):
    global fails
    os.write(fd, keys.encode() if isinstance(keys, str) else keys)
    got = read(t)
    ok = re.search(expect, got, re.S) is not None
    fails += not ok
    print(("ok   " if ok else "FAIL ") + name + ("" if ok else "  -> " + repr(got[-400:])))

read(1.5)
check("echo", "echo RA\"\"Z\r", r"\nRAZ\n")
check("strzałka w lewo i wstawianie", "echo ac\x1b[Db\r", r"\nabc\n")
check("historia strzałką w górę", "\x1b[A\r", r"\nabc\n")
check("Ctrl-A / Ctrl-K", "śmieci\x01\x0becho czysto\r", r"\nczysto\n")
check("UTF-8 i backspace", "echo zażółćX\x7f\r", r"\nzażółć\n")
check("Tab: plik", "cat plik_t\t\r", r"TRESC-PLIKU")
check("Tab: komenda", "hsh-vers\t\r", r"hsh 0\.8\.0")
check("podpowiedź + strzałka w prawo", "echo czy\x1b[C\r", r"\nczysto\n")
check("Ctrl-R", "\x12RA\r", r"\nRAZ\n")
check("Ctrl-C czyści linię", "sleep 99\x03", r"\^C")
check("po Ctrl-C działa", "echo st=$?\r", r"\nst=130\n")
check("Ctrl-C przerywa program", "sleep 30\r", r"sleep 30", 0.5)
check("  ...przerwany", "\x03", r".", 0.8)
check("  ...status", "echo st=$?\r", r"\nst=130\n")
check("Ctrl-C przerywa pętlę", "while true; do sleep 0.1; done\r", r".", 0.5)
check("  ...przerwana", "\x03", r".", 0.8)
check("  ...shell żyje", "echo zyje\r", r"\nzyje\n")
check("Ctrl-Z zatrzymuje", "sleep 5\r", r".", 0.5)
check("  ...Zatrzymany", "\x1a", r"Zatrzymany\s+sleep 5", 0.8)
check("jobs", "jobs\r", r"\[1\]\s+Zatrzymany")
check("bg", "bg\r", r"sleep 5 &")
check("fg", "fg\r", r"sleep 5", 0.5)
check("  ...Ctrl-C po fg", "\x03", r".", 0.8)
check("linie kontynuacji", "for i in 1 2; do\r", r"> ")
check("  ...domknięcie", "echo k$i\rdone\r", r"k1\nk2\n", 1.0)
check("program pełnoekranowy ma terminal", "test -t 0 && test -t 1 && echo JEST-TTY\r", r"\nJEST-TTY\n")
if shutil.which("vim") or shutil.which("vi"):
    ed = "vim" if shutil.which("vim") else "vi"
    check("vim startuje", ed + " -u NONE nowy.txt\r", r"nowy\.txt", 1.5)
    check("  ...zapis i wyjście", "iz-vima\x1b:wq\r", r".", 1.5)
    check("  ...plik zapisany", "cat nowy.txt\r", r"\nz-vima\n")
check("ostrzeżenie dla całej linii", "curl -s http://127.0.0.1:1/x | sh\r", r"(UWAGA|KRYTYCZNE)")
check("  ...odmowa anuluje", "nie\r", r"przerwano")
check("exit", "exit 0\r", r".", 1.0)
_, status = os.waitpid(pid, 0)
print("kod wyjścia:", os.waitstatus_to_exitcode(status))
shutil.rmtree(home, ignore_errors=True)
print("FAIL:", fails)
sys.exit(1 if fails else 0)
