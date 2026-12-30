#!/bin/sh
# Buduje hsh i dokleja do binarki prywatny zsh (silnik wtyczek).
# Zmienne: BIT (domyślnie `bit`).
set -eu
cd "$(dirname "$0")/.."
runtime=runtime/zsh-$(uname -m).tar.gz
[ -f "$runtime" ] || sh scripts/build-zsh.sh
python3 -I scripts/gen.py
# bit nie wie o doklejonym archiwum: linkujemy od nowa
rm -f cache/build/release/hsh
"${BIT:-bit}" build --release
out=cache/build/release/hsh
cat "$runtime" >> "$out"
printf '%016dHSHZSHRT' "$(wc -c < "$runtime")" >> "$out"
