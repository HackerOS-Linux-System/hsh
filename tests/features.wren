#!/usr/bin/env python3
"""Testy funkcji, których bash nie ma albo robi inaczej: flagi, .hk, historia, z, hsh-store.

Użycie: python3 tests/features.py cache/build/release/hsh
Wtyczki zsh są sprawdzane, gdy w PATH jest git (zsh bierze z binarki). Sieć nie jest potrzebna.
"""
import fcntl, os, pty, re, select, shutil, struct, subprocess, sys, tempfile, termios, time

HSH = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "cache/build/release/hsh")
failed = []
passed = 0


def check(name, ok, got=""):
    global passed
    if ok:
        passed += 1
    else:
        failed.append(name)
        print(f"FAIL: {name}\n{got[-800:]}\n")


def env_for(home):
    env = {k: v for k, v in os.environ.items() if not k.startswith("HSH_")}
    env.update(HOME=home, TERM="xterm", USER="tester")
    return env


def run(home, *args, stdin="", argv0=None):
    p = subprocess.run([argv0 or HSH, *args], executable=HSH, input=stdin, env=env_for(home), cwd=home,
                       capture_output=True, text=True, timeout=60)
    return p.returncode, p.stdout + p.stderr


def session(home, lines, wait=0.7):
    pid, fd = pty.fork()
    if pid == 0:
        os.chdir(home)
        os.execve(HSH, ["hsh"], env_for(home))
    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", 30, 100, 0, 0))
    out = b""

    def drain(seconds):
        nonlocal out
        end = time.time() + seconds
        while time.time() < end:
            if select.select([fd], [], [], 0.05)[0]:
                try:
                    data = os.read(fd, 65536)
                except OSError:
                    return
                if not data:
                    return
                out += data

    drain(1.5)
    for line in lines:
        os.write(fd, line.encode())
        drain(wait)
    try:
        os.kill(pid, 9)
    except ProcessLookupError:
        pass
    os.waitpid(pid, 0)
    os.close(fd)
    return re.sub(r"\x1b\[[0-9;?]*[a-zA-Z]|\r|\x1b\][^\x07]*\x07", "", out.decode("utf-8", "replace"))


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(text)


def read(path):
    try:
        with open(path) as f:
            return f.read()
    except OSError:
        return ""


def main(top):
    home = os.path.join(top, "home")
    os.makedirs(home)
    write(f"{home}/.hshrc", """! test
[shell]
-> autocd => true
[aliases]
-> hi => echo czesc
[env]
-> GREETING => witaj ${env:USER}
[scripts]
-> script1 => echo apt update
-> dwa => ["echo raz", "echo dwa $1"]
[hooks]
-> chpwd => echo CHPWD $PWD
""")
    write(f"{home}/.profile", "export Z=z_profilu\n")

    _, o = run(home, "-ic", 'hi; echo "$GREETING"; script1; dwa trzy')
    check(".hk: aliasy, env, skrypty", o.split("\n")[:5] == ["czesc", "witaj tester", "apt update", "raz", "dwa trzy"], o)
    _, o = run(home, "-lc", "echo $Z")
    check("-lc czyta ~/.profile", o.strip() == "z_profilu", o)
    _, o = run(home, "-c", "echo $Z", argv0="-hsh")
    check("argv0 z minusem = login", o.strip() == "z_profilu", o)
    _, o = run(home, "--noprofile", "-lc", "echo [$Z]")
    check("--noprofile", o.strip() == "[]", o)
    code, o = run(home, "-ec", "false; echo NIE")
    check("-ec", code == 1 and "\nNIE" not in o, o)
    _, o = run(home, "-s", "a1", stdin="echo $1\n")
    check("-s", o.strip() == "a1", o)
    _, o = run(home, "-ic", "alias nowy 2>/dev/null; printf '[aliases]\\n-> nowy => echo n\\n' >> ~/.hshrc; hsh-reload; alias nowy")
    check("hsh-reload", "nowy" in o and "echo n" in o, o)

    old = os.path.join(top, "old")
    write(f"{old}/.hshrc", '[aliases]\ngs = "git status"  # komentarz\n')
    _, o = run(old, "-ic", "alias gs")
    check("migracja INI -> .hk", "git status" in o and "-> gs => git status" in read(f"{old}/.hshrc")
          and os.path.isfile(f"{old}/.hshrc.ini.bak"), o)

    custom = os.path.join(top, "custom")
    write(f"{custom}/.hshrc", "[prompt]\n-> format => P<{basename}|{symbol}>\n")
    o = session(custom, ["echo dziala\r"])
    check("własny [prompt] format", "P<" in o and "\ndziala\n" in o and "fatal:" not in o, o)

    os.makedirs(f"{home}/proj/alpha")
    o = session(home, [c + "\r" for c in [
        "export API_TOKEN=abcd1234secret", "  echo ze_spacja", "compass=north", "echo pierwsze", "echo !$",
        "cd proj/alpha", "cd", "z alp", "pwd", "cd", "proj", "pwd"]])
    hist, audit = read(f"{home}/.hsh_history"), read(f"{home}/.hsh-audit.log")
    check("sekret poza historią i logiem", "abcd1234secret" not in hist + audit and "API_TOKEN=[REDACTED]" in hist, hist)
    check("spacja na początku = poza historią", "ze_spacja" not in hist + audit, hist)
    check("compass to nie hasło", "compass=north" in hist, hist)
    check("!$", "echo pierwsze\n" in hist and hist.count("echo pierwsze") >= 2, hist)
    check("z i hook chpwd", f"CHPWD {home}/proj/alpha" in o and f"\n{home}/proj/alpha\n" in o, o)
    check("autocd", f"\n{home}/proj\n" in o, o)
    for f in [".hsh_history", ".hsh-audit.log"]:
        check(f"{f} tylko dla właściciela", os.path.exists(f"{home}/{f}") and os.stat(f"{home}/{f}").st_mode & 0o077 == 0)

    if not shutil.which("git"):
        print("pominięto testy wtyczek: brak git")
        return

    def repo(path, files):
        for name, text in files.items():
            write(f"{path}/{name}", text)
        git = ["git", "-C", path, "-c", "user.email=t@t", "-c", "user.name=t"]
        for args in (["init", "-q"], ["add", "-A"], ["commit", "-q", "-m", "x"]):
            subprocess.run(git + args, check=True)

    repo(f"{top}/index", {"README.md": "## Plugins\n\n- [demo](https://github.com/x/demo) - [Opis](https://x) dema.\n"
                          "## Themes\n\n- [mono](https://github.com/x/mono) - Motyw.\n"})
    repo(f"{top}/demo", {"demo.plugin.zsh": "alias dm='echo z-wtyczki'\nexport DEMO_VAR=1\n"
                         "function demo_cd() { cd /usr && export DEMO_BACK=$1 }\nfunction _ukryta() { }\n"
                         "function w() { }\nzle -N w\n"})
    repo(f"{top}/mono", {"mono.zsh-theme": "PROMPT='MOTYW %~ > '\n"})
    extra = f"HSH_PLUGIN_INDEX=file://{top}/index; "
    _, o = run(home, "-c", extra + "hsh-store refresh; hsh-store search dema")
    check("indeks i szukanie", "2 pozycji" in o and "demo\tplugin" in o, o)
    _, o = run(home, "-c", f"hsh-store install file://{top}/demo")
    check("instalacja wtyczki", "aliasy: 1" in o and "ZLE" in o, o)
    _, o = run(home, "-ic", 'dm; echo $DEMO_VAR; demo_cd wrocilo; pwd; echo $DEMO_BACK; type _ukryta')
    check("alias, zmienna, funkcja zsh z powrotem katalogu",
          [x for x in o.split("\n") if not x.startswith("CHPWD")][:4] == ["z-wtyczki", "1", "/usr", "wrocilo"], o)
    _, o = run(home, "-c", f"hsh-store install file://{top}/mono theme; hsh-store theme mono; hsh-store list")
    check("motyw", "aktywny motyw" in o, o)
    o = session(home, ["true\r"], wait=1.0)
    check("prompt z motywu zsh", "MOTYW ~ >" in o, o)
    o = session(home, ["hsh-store\r", "/", "dem", "\r", "q", "echo po-tui\r"], wait=1.0)
    check("pełnoekranowe TUI", "Wtyczki" in o and "demo" in o and "\npo-tui" in o, o)
    _, o = run(home, "-c", "hsh-store theme off; hsh-store disable demo; hsh-store remove demo; hsh-store list")
    check("wyłączanie i usuwanie", "demo\t" not in o and not os.path.exists(f"{home}/.hackeros/hsh/plugins/repos/local__demo"), o)


with tempfile.TemporaryDirectory() as top:
    main(os.path.realpath(top))
print(f"pass={passed} fail={len(failed)}")
sys.exit(1 if failed else 0)
