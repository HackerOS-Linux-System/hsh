#!/usr/bin/env python3
"""Undo, yank, vi, zmiana rozmiaru, uzupełnianie z plików, git w tle, dwie sesje.
Użycie: python3 tests/pty_extra.py ./build/hsh"""
import fcntl, os, pty, re, select, shutil, struct, subprocess, sys, tempfile, termios, time

HSH = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "build/hsh")
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
home = tempfile.mkdtemp()
open(f"{home}/.hsh_history.rich", "w").write("100\techo stara-historia\n")
repo = f"{home}/repo"
os.mkdir(repo)
git = lambda *a: subprocess.run(["git", "-C", repo, *a], check=True, capture_output=True)
git("init", "-q", "-b", "glowna")
git("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "--allow-empty", "-m", "x")
git("branch", "galaz-testowa")
# wolny git: tylko `status` śpi 1,5 s
os.mkdir(f"{home}/slow")
open(f"{home}/slow/git", "w").write('#!/bin/sh\ncase "$*" in *status*) sleep 1.5;; esac\nexec %s "$@"\n' % shutil.which("git"))
os.chmod(f"{home}/slow/git", 0o755)

ANSI = re.compile(r"\x1b\[[0-9;?]* ?[A-Za-z]|\r")

def spawn(extra_path=""):
    pid, fd = pty.fork()
    if pid == 0:
        os.chdir(home)
        os.environ.update(HOME=home, TERM="xterm", HSH_COMPLETIONS=f"{ROOT}/completions")
        os.environ["PATH"] = extra_path + os.environ["PATH"]
        os.execv(HSH, ["hsh"])
    return pid, fd

def read(fd, t=0.6):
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
    return ANSI.sub("", out.decode("utf-8", "replace"))

fails = 0
def check(name, fd, keys, expect, t=0.6, absent=None):
    global fails
    if keys:
        os.write(fd, keys.encode())
    got = read(fd, t)
    ok = re.search(expect, got, re.S) is not None and not (absent and re.search(absent, got))
    fails += not ok
    print(("ok   " if ok else "FAIL ") + name + ("" if ok else "  -> " + repr(got[-500:])))

pid, fd = spawn()
read(fd, 2.0)
check("migracja starej historii", fd, "history\r", r"stara-historia")
check("undo (Ctrl-_)", fd, "echo abc def\x1f\r", r"\nabc\n")
check("Ctrl-W i Ctrl-Y", fd, "echo jeden dwa\x17\x17\x19 koniec\r", r"\njeden dwa koniec\n")
check("Ctrl-K i Ctrl-Y", fd, "echo XY\x1b[D\x1b[D\x0b\x19\x19\r", r"\nXYXY\n")
check("set -o vi", fd, "set -o vi\r", r".")
check("vi: ESC 0 w cw", fd, "echo zle slowo\x1b0wcwdobre\x1b\r", r"\ndobre slowo\n")
check("vi: dd i nowa linia", fd, "smieci\x1bddiecho po-dd\r", r"\npo-dd\n")
check("vi: x oraz u", fd, "echo qwe\x1bxu\r", r"\nqwe\n")
check("set -o emacs", fd, "set -o emacs\r", r".")
check("Tab z opisami", fd, "git \t\t", r"checkout\s+.*przełącz gałąź", 1.0)
check("  ...anulowanie", fd, "\x03", r"\^C")
check("Tab: gałąź z polecenia w pliku", fd, "cd repo\rgit checkout gal\t", r"galaz-testowa", 1.5)
check("  ...czyszczenie", fd, "\x03", r".")
long = "echo " + "a" * 100
check("długa linia", fd, long, r"aaaa")
fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", 24, 40, 0, 0))
check("przerysowanie po zmianie rozmiaru", fd, "", r"echo a{20}")
check("  ...linia cała", fd, "\r", r"\na{40}")

pid2, fd2 = spawn()
read(fd2, 2.0)
os.write(fd, b"echo z-pierwszej\r"); read(fd)
os.write(fd2, b"echo z-drugiej\r"); read(fd2)
os.write(fd, b"echo znow-pierwsza\r"); read(fd)
os.write(fd, b"exit\r"); read(fd)
os.write(fd2, b"exit\r"); read(fd2)
hist = open(f"{home}/.hsh_history").read()
ok = all(x in hist for x in ("z-pierwszej", "z-drugiej", "znow-pierwsza", "stara-historia"))
fails += not ok
print("ok   dwie sesje nie nadpisują historii" if ok else "FAIL historia: " + hist)

pid3, fd3 = spawn(f"{home}/slow:")
read(fd3, 2.0)
t0 = time.time()
check("wolny git nie blokuje promptu", fd3, "cd repo\r", r"glowna…", 0.7)
check("  ...pisanie działa w trakcie", fd3, "echo w-trakcie", r"w-trakcie", 0.3)
check("  ...prompt odświeża się sam", fd3, "", r"glowna\)", 2.0)
check("  ...z zachowaną linią", fd3, "\r", r"\nw-trakcie\n")
os.write(fd3, b"exit\r"); read(fd3)
shutil.rmtree(home, ignore_errors=True)
print("FAIL:", fails)
sys.exit(1 if fails else 0)
