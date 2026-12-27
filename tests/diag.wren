#!/bin/bash
# Testy analizy i raportów błędów. Użycie: bash tests/diag.wren ./cache/build/release/hsh
export LC_ALL=C.UTF-8 NO_COLOR=1
unset HSH_DIAG NIDUS_STYLE
HSH=$(realpath "${1:-build/hsh}")
tmp=$(mktemp -d); cd "$tmp" || exit 2
pass=0; fail=0
# nazwa, skrypt, oczekiwany kod, oczekiwany stdout, wzorzec w stderr
t() {
  printf '%s\n' "$2" > s.sh
  out=$(timeout 5 "$HSH" s.sh 2>err); code=$?
  if [ "$code" = "$3" ] && [ "$out" = "$4" ] && { [ -z "$5" ] || grep -q -- "$5" err; }; then pass=$((pass+1))
  else fail=$((fail+1)); echo "FAIL $1 (kod $code, stdout: $out)"; cat err; fi
}
t "brak fi"            $'echo A\nif true; then echo B'     2 ""  "hsh::syntax"
t "cudzysłów"          $'echo A\necho "x'                  2 ""  "niedomknięty"
t "błąd w \$()"        $'echo A\nx=$(if true; then)'       2 ""  "podstawieniu"
t "błąd w backtickach" $'echo A\nx=`echo |`'               2 ""  "podstawieniu"
t "poprawne"           $'echo "$(echo \'(\') $((1+(2)))"'  0 "( 3" ""
t "apostrofy"          "echo '\$(if'"                      0 '$(if' ""
t "brak polecenia"     'nie_ma_takiego_xyz'                127 "" "hsh::runtime"
t "set -u"             $'set -u\necho $BRAK'               1 ""  "niezdefiniowana"
t "set -e"             $'set -e\nfalse\necho nie'          1 ""  "set -e"
printf 'echo A\nbreak\n' > s.sh
out=$("$HSH" -n s.sh 2>err)
if [ $? = 0 ] && [ -z "$out" ] && grep -q "poza pętlą" err; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL -n"; cat err; fi
rm -rf "$tmp"
echo "pass=$pass fail=$fail"
[ $fail = 0 ]
