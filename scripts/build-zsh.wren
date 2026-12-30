#!/bin/sh
# Buduje prywatny, statyczny zsh dla hsh -> runtime/zsh-<arch>.tar.gz
# Potrzebne: git, gcc, make, autoconf, libncurses-dev (biblioteki statyczne), python3.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
tag=zsh-5.9
work=$root/cache/zsh
mkdir -p "$work" "$root/runtime"
[ -d "$work/src" ] || git clone --depth 1 --branch "$tag" https://github.com/zsh-users/zsh.git "$work/src"
cd "$work/src"
[ -x configure ] || ./Util/preconfig
CFLAGS="-O2 -std=gnu11" LDFLAGS=-static ./configure --prefix=/hsh-zsh --disable-dynamic --disable-gdbm \
    --disable-pcre --disable-cap --enable-multibyte --with-term-lib="ncursesw tinfo" \
    --enable-fndir=/hsh-zsh/functions --disable-etcdir --disable-zshenv --disable-zprofile \
    --disable-zlogin --disable-zshrc --disable-zlogout --with-tcsetpgrp
# moduły, których używają wtyczki, muszą być wkompilowane na stałe
python3 -I - <<'PY'
import re
s = open("config.modules").read()
for m in ("datetime stat system zpty zselect mathfunc regex langinfo terminfo termcap net/socket net/tcp "
          "files mapfile nearcolor zprof param/private parameter zutil").split():
    s = re.sub(r"^(name=zsh/%s modfile=\S+) link=\S+" % m, r"\1 link=static", s, flags=re.M)
open("config.modules", "w").write(s)
PY
make prep >/dev/null 2>&1 || true
make -j"$(nproc)" -C Src
rm -rf "$work/rt" "$work/dest"
make install.fns DESTDIR="$work/dest"
mkdir -p "$work/rt/bin" "$work/rt/functions"
cp Src/zsh "$work/rt/bin/zsh"
strip "$work/rt/bin/zsh"
cp -R "$work/dest/hsh-zsh/functions/." "$work/rt/functions/"
cp LICENCE "$work/rt/"
tar -C "$work/rt" -czf "$root/runtime/zsh-$(uname -m).tar.gz" .
echo "gotowe: runtime/zsh-$(uname -m).tar.gz"
