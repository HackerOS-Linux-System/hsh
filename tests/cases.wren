echo hello world

cd /tmp && pwd

false || echo or-ok; true && echo and-ok

echo a; echo b

printf '%s\n' c b a | sort | head -2

x=5; echo "x=$x ${x}y '$x'"; echo '$x'

a="1  2   3"; for i in $a; do echo "[$i]"; done; for i in "$a"; do echo "[$i]"; done

echo $((2+3*4)) $(( (1<<4) | 3 )) $((10/3)) $((7%3)) $((5>3?11:22))

i=0; while [ $i -lt 3 ]; do echo w$i; i=$((i+1)); done

i=0; until ((i>=2)); do echo u$i; ((i++)); done

for ((i=0;i<3;i++)); do echo c$i; done

for i in 1 2 3 4; do [ $i = 2 ] && continue; [ $i = 4 ] && break; echo $i; done

for f in foo.c bar.h baz; do case $f in *.c) echo C;; *.h|*.hpp) echo H;; *) echo other;; esac; done

f() { echo "n=$# first=$1"; return 3; }; f a "b c"; echo $?

g() { for x in "$@"; do echo "<$x>"; done; }; g "a b" c

echo $(echo nested $(echo deep)) `echo tick`

cat <<E
hi $((1+1)) "q"
E

cat <<'E'
raw $HOME
E

cat <<<"here string"

echo out > /tmp/_t1; echo more >> /tmp/_t1; cat < /tmp/_t1; rm /tmp/_t1

ls /nonexistent 2>/dev/null; echo $?

{ echo g1; echo g2; } | wc -l

(cd /; pwd); x=1; (x=2); echo $x

p=/a/b/file.tar.gz; echo ${p##*/} ${p%.gz} ${p#*/} ${#p}

unset z; echo ${z:-def} ${z:=set} $z ${z:+alt}

! false && echo negated

false | true; echo $?; set -o pipefail; false | true; echo $?

trap 'echo bye' EXIT; echo working

export V=1; sh -c 'echo $V'; W=2 sh -c 'echo $W'; echo "[$W]"

sleep 0.2 & wait; echo waited

set -- x y z; shift; echo $# $1

if false; then echo a; elif true; then echo b; else echo c; fi

n=0; while read line; do n=$((n+1)); done <<E
1
2
E

echo $n

printf 'p q\n' | { read a b; echo "$b $a"; }

alias hi='echo aliased'

eval 'y=7'; echo $y

echo *.nomatch_zz "a*b"

type cd >/dev/null && echo typed

set -e; false; echo unreachable

while true; do break; done; echo "zażółć gęślą" | tr -d ' '

( echo s1; echo s2 ) | wc -l

f() { echo in-func; echo again; }; f | tr a-z A-Z

x=$(printf 'a b'); set -- $x; echo $#; set -- "$x"; echo $#

echo "a\"b" 'c\d' e\ f "\$HOME" "x\ny"

v="*"; echo "$v"; e=""; printf '[%s]' $e "$e"; echo

case "a*b" in "a*b") echo lit;; a*) echo glob;; esac

arr=1; arr+=2; echo $arr

if [ -d /tmp ] && [ ! -f /nonexistent ]; then echo ok; fi

for i in 1 2 3; do for j in a b; do [ $j = b ] && continue 2; echo $i$j; done; done

echo one \
two

exit 7

cd /tmp; : > _g1.zz; : > _g2.zz; echo *.zz "*.zz"; rm _g1.zz _g2.zz

f() { local q=in; echo $q; }; q=out; f; echo $q

echo err >&2 2>/dev/null; echo x 2>&1 >/dev/null; { echo a; ls /nx; } >/dev/null 2>&1; echo $?

n=$(seq 1 20000 | wc -l); echo $n

yes | head -1; echo $?

a='x y'; b=$a; echo "$b"

X=abc; echo ${X:-$(echo no)} "${Y:-d e}"
