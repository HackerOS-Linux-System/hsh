a=(one "two three" four); echo ${#a[@]} ${a[1]} "${a[-1]}" $a; for x in "${a[@]}"; do echo "<$x>"; done

a=(); a+=(x y); a[5]=z; a+=(w); echo "${!a[@]}" "${a[*]}" ${#a[@]}; unset 'a[5]'; echo ${a[@]}

a=(1 2 3 4 5); echo ${a[@]:1:2} ${a[@]:3}; i=2; echo ${a[i]} ${a[i+1]} $((a[0]+a[4])); ((a[0]+=10)); echo ${a[0]}

declare -A m; m[foo]=1; m["b c"]=2; k=foo; echo ${m[$k]} ${m["b c"]} ${#m[@]}

e=(); printf '[%s]' x "${e[@]}" y; echo

f() { local a=(in side); echo ${a[@]}; }; a=(out er); f; echo ${a[@]}

a=($(printf 'q w e')); echo ${#a[@]}; a=("${a[@]}" r); echo ${a[@]}

v=hello_world_hello; echo ${v/hello/bye} ${v//l/L} ${v/#hel/HEL} ${v/%llo/LLO} ${v//_} ${v//?o/0}

v=abcdefgh; echo ${v:2} ${v:2:3} ${v: -3} ${v:1:-2} ${#v}; w=zażółć; echo ${w:2:3} ${#w}

set -- p q r s; echo ${@:2:2}; echo "${@:3}"

echo {a,b,c} x{1..3}y {a..e} {3..1} {01..03} a{b,c{d,e}}f "{n,m}" \{n,m} {solo} ${HOME:+ok}

echo pre{,fix} {1..9..3}; for i in {1..3}; do echo -n $i; done; echo

x=foo.tar.gz; [[ $x == *.gz ]] && echo gz; [[ $x != "*.gz" ]] && echo lit; [[ -n $x && ! -z $x ]] && echo nz

[[ -d /tmp && ( -f /nonexistent || 3 -lt 10 ) ]] && echo complex; [[ abc < abd ]] && echo lt; [[ "a b" == "a b" ]] && echo sp

s=ab123cd; if [[ $s =~ ^([a-z]+)([0-9]+) ]]; then echo ${BASH_REMATCH[1]}-${BASH_REMATCH[2]}; fi; re='^ab'; [[ $s =~ $re ]] && echo var; [[ $s =~ "^ab" ]] || echo quoted-literal

p='a*'; [[ abc == $p ]] && echo pat; case abc in $p) echo casepat;; esac

while getopts "ab:c" o -a -b val -cbX rest; do echo "$o=$OPTARG"; done; echo $OPTIND

g() { local OPTIND=1 o; while getopts ":x:y" o; do echo $o:$OPTARG; done; shift $((OPTIND-1)); echo "rest=$*"; }; g -y -x 1 z; g -q -x

umask 027; umask; sh -c umask

ulimit -n 100; ulimit -n; sh -c 'ulimit -n'

printf 'a b c\n' | { read -a r; echo ${#r[@]} ${r[2]}; }

a=(x.c y.c); echo "${a[@]/%.c/.o}" ${a[@]#x} "${a[@]%%.*}"

set -e; [[ a == a ]]; ((1)); echo still; [[ a == b ]]; echo unreachable

set -e; if [[ a == b ]]; then :; fi; [[ x == y ]] || echo fine; echo end
