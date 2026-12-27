[ 1 -lt 2 ]; echo $?; [ a = b ]; echo $?; [ -z "" ]; echo $?; [ ! -d /nie ]; echo $?

test -f /etc/passwd -a -d /tmp && echo y; [ \( 1 -eq 1 \) -o x = y ] && echo z; [ "!" = "!" ]; echo $?

[ 1 -eq a ] 2>/dev/null; echo $?; [ ]; echo $?; [ -n ]; echo $?

echo -n a; echo -e 'b\tc\x41\0101'; echo -E 'x\ny'; echo -x -n

echo -e 'a\cb'; echo

printf '%05.1f|%-4s|%x|%o|%+d|%*d|%c\n' 2.5 a 255 8 3 4 7 xyz

printf '%s-%s\n' 1 2 3; printf '%d\n' "'A" 0x1f; printf '%b|%%\n' 'a\tb'

printf -v a '%03d' 5; echo $a; printf -v 'b[2]' x; echo ${b[2]}

printf '%q\n' 'a b' "it's" ''

printf 'a\0b\0' | tr '\0' ,

printf 'za\xc5\xbc\xc3\xb3\xc5\x82\xc4\x87\n'; echo -e '\u0105'

IFS=: read a b <<< "1:2"; echo "a=$a b=$b"

IFS=: read a b c <<< "1::3"; echo "$a|$b|$c"; IFS=: read a b <<< "1:2:"; echo "$a|$b"; IFS=: read a b <<< "1:2:3:"; echo "$a|$b"

while IFS=, read -r x y; do echo "$y $x"; done <<< "a,b"

read -a arr <<< "  p  q  r "; echo ${#arr[@]} ${arr[2]}

read -r line <<< 'a\b'; echo "$line"; read line <<< 'a\ b\\c'; echo "$line"

printf 'ab\\\ncd\n' | { read v; echo $v; }

IFS= read -r v <<< "  x  "; echo "[$v]"

printf 'x:y' | { read -d : a; echo $a; }; read -n 3 v <<< abcdef; echo $v

set -C; echo 1 > nc; echo 2 > nc; echo $?; cat nc; echo 3 >| nc; cat nc; echo 4 > /dev/null; echo $?; rm nc

set -euo pipefail; false; echo nie

set -eo pipefail; false | true; echo nie

set -x -- ; set +x; set a b c; echo $# $2

[ $UID -ge 0 ] && [ $EUID -ge 0 ] && [ $PPID -gt 0 ] && echo ids; [ -n "$HOSTNAME" ] && echo host

a=$RANDOM; b=$RANDOM; [ "$a$b" != "" ] && [ $a -lt 32768 ] && echo r; SECONDS=10; [ $SECONDS -ge 10 ] && echo s; [ $EPOCHSECONDS -gt 1700000000 ] && echo e

echo $LINENO
echo $LINENO; f() {
  echo $LINENO
}
f
x=$(echo $LINENO); echo $x

true | false | true; echo ${PIPESTATUS[@]}; false; echo ${PIPESTATUS[0]}; echo ${#PIPESTATUS[@]}

echo $'a\tb\x41\'q'; x=$'1\n2'; echo "$x"; echo "$'n'"

cat <(echo x) <(echo y); while read l; do echo "[$l]"; done < <(printf 'p\nq\n'); diff <(echo a) <(echo a) && echo same

echo hi > >(cat)

v=abc; echo ${v^^} ${v^} ${v^^[b]}; w=ABC; echo ${w,,} ${w,}; a=(x y); echo ${a[@]^^}; p=zażółć; echo ${p^^}

x=1; r=x; echo ${!r}; a=(5 6); r='a[1]'; echo ${!r}; unset y; r=y; echo ${!r:-def}

mapfile -t a <<< $'x\ny'; echo ${#a[@]} ${a[1]}; readarray b < <(printf 'q\n'); echo "${b[0]}|"

printf '1\n2\n3\n4\n' | { mapfile -t -s 1 -n 2 m; echo ${m[@]}; }

trap 'echo err $?' ERR; false; true; f(){ false; }; f; if false; then :; fi; false || true; echo end

trap "echo u" USR1; kill -USR1 $$; echo ok

trap 'echo two' SIGUSR2; kill -s USR2 $$; echo ok; trap

kill -l 9; kill -l TERM

let i=1+2 'i*=4'; echo $i; let 0; echo $?

echo ~root; x=~root; echo $x; echo ~nobody_xyz

case a in a) echo 1;& b) echo 2;; c) echo 3;; esac; case a in a) echo 4;;& z) echo 5;; *) echo 6;; esac

shopt -s nullglob; echo zz*; [ -n x ]; echo $?; for f in qq*; do echo no; done; echo done

set -f; echo /et*

PS3='? '; select x in a b; do echo "$x:$REPLY"; break; done <<< 2

select x in a b; do echo $x; done <<< 1; echo $?

coproc cat; echo hej >&${COPROC[1]}; read l <&${COPROC[0]}; echo $l; eval "exec ${COPROC[1]}>&-"; wait; echo ok

coproc W { read a; echo "got $a"; }; echo z >&${W[1]}; read -u ${W[0]} r; echo $r

exec 3>f3; echo hi >&3; exec 3>&-; cat f3; rm f3

a=(); for ((i=0;i<2000;i++)); do [ $i -ge 0 ] && a+=($i); done; echo ${#a[@]}

echo abc>q; echo "$(<q)"; x=$(< q); echo $x; rm q

echo "$(</nie/ma)" 2>/dev/null; echo $?

a="x y"; b='q"$`\'; declare -p a b

n=$'1\n2'; declare -p n; e=; declare -p e

arr=(1 "a b"); declare -p arr; declare -A m=([k]="v w"); declare -p m

export Z=1; declare -p Z; readonly R=2; declare -p R; declare -p nie_ma 2>/dev/null; echo $?

f(){ :; }; declare -F f; declare -F g; echo $?

export ZZ=3; export -p | grep ' ZZ='; readonly Q=4; readonly -p | grep ' Q='

shopt -s extglob
for w in a ab abb b ac; do case $w in a?(b)) echo "1 $w";; a+(b)) echo "2 $w";; !(a*)) echo "3 $w";; *) echo "4 $w";; esac; done

shopt -s extglob
[[ foobar == @(foo|baz)bar ]] && echo y; [[ abab == *(ab) ]] && echo z; [[ aXb == a!(X)b ]] || echo n; [[ "" == ?(a) ]] && echo e

shopt -s extglob
v=aaabbb; echo ${v##+(a)} ${v%%+(b)} ${v//+(a)/x}; s="  x  "; echo "[${s##+( )}]"

shopt -s extglob
mkdir -p eg/sub; touch eg/a.c eg/b.h eg/c.o eg/.hid eg/sub/d.c; echo eg/!(*.o); echo eg/*.@(c|h); echo eg/@(sub)/*; echo eg/+([0-9]); echo "eg/@(a.c)"; rm -r eg

shopt -s extglob
a=@(x|y); echo "$a"; [[ x == $a ]] && echo m; [[ "@(x)" == "@(x)" ]] && echo lit

! (exit 1) && echo neg; !(false) && echo neg2

{ sleep 0.4; echo x; } | { read -t 0.05 v; echo "$? [$v]"; }

echo hi | { read -t 2 v; echo "$? $v"; }; read -t 1 v < /dev/null; echo $?

{ printf abc; sleep 0.5; } | { read -t 0.1 v; echo "$? [$v]"; }

read -t x v 2>/dev/null; echo $?

s=$SECONDS; echo >(sleep 3) >/dev/null; [ $((SECONDS - s)) -lt 2 ] && echo nieblokuje
