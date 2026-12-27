#!/bin/bash
# Testy różnicowe: każdy przypadek w hsh i w bashu, porównanie stdout + kodu wyjścia.
# Użycie: bash tests/run.wren ./cache/build/release/hsh
export LC_ALL=C.UTF-8
HSH=$(realpath "${1:-build/hsh}")
DIR=$(cd "$(dirname "$0")" && pwd)
pass=0; fail=0
tmp=$(mktemp -d)
# przypadki rozdziela pusta linia; pliki mogą mieć rozszerzenie .sh albo .wren
files=()
for name in cases more compat; do
  if [ -f "$DIR/$name.sh" ]; then files+=("$DIR/$name.sh")
  elif [ -f "$DIR/$name.wren" ]; then files+=("$DIR/$name.wren")
  else echo "brak pliku z przypadkami: $name" >&2; exit 2; fi
done
awk -v d="$tmp" 'BEGIN { RS = "" } { f = sprintf("%s/%03d", d, ++n); print > f; close(f) }' "${files[@]}"
for f in "$tmp"/*; do
  want=$(cd "$tmp" && bash "$f" 2>/dev/null); wc_=$?
  got=$(cd "$tmp" && timeout 5 "$HSH" "$f" 2>/dev/null); gc=$?
  if [ "$want" == "$got" ] && [ $wc_ == $gc ]; then pass=$((pass+1)); else
    fail=$((fail+1)); echo "FAIL:"; cat "$f"; echo "--- bash ($wc_): $want"; echo "--- hsh ($gc): $got"; fi
done
rm -rf "$tmp"
echo "pass=$pass fail=$fail"
[ $fail = 0 ]
