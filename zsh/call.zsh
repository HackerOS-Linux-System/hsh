# hsh: wywołanie funkcji z wtyczki zsh. $1 = plik, $2 = katalog, $3 = funkcja, reszta = argumenty
_hsh_file=$1
_hsh_dir=$2
_hsh_func=$3
shift 3
zle() { return 0 }
bindkey() { return 0 }
compdef() { return 0 }
autoload -Uz colors add-zsh-hook is-at-least; colors
typeset -A _hsh_env
for _hsh_k in ${(k)parameters[(R)*export*]}; do _hsh_env[$_hsh_k]=${(P)_hsh_k}; done
ZSH_CACHE_DIR=${TMPDIR:-/tmp}
fpath=($_hsh_dir $_hsh_dir/functions $fpath)
if [[ $_hsh_file == */plugins/* && -r ${_hsh_file%/plugins/*}/lib/git.zsh ]]; then
  ZSH=${_hsh_file%/plugins/*}
  for _hsh_k in $ZSH/lib/{async_prompt,functions,git}.zsh(N); do source $_hsh_k; done
fi
source $_hsh_file >/dev/null </dev/null
(( $+functions[$_hsh_func] )) || autoload -Uz $_hsh_func
# katalog i zmienne wracają do hsh także wtedy, gdy funkcja zrobi `exit`
_hsh_back() {
  [[ -n $HSH_BRIDGE_OUT ]] || return 0
  {
    print -rn -- $'\x1eC\x1f'$PWD
    for _hsh_k in ${(k)parameters[(R)*export*]}; do
      [[ $_hsh_k == (PWD|OLDPWD|SHLVL|_|HSH_BRIDGE_OUT|HSH_DEPTH) ]] && continue
      [[ $_hsh_env[$_hsh_k] == ${(P)_hsh_k} ]] || print -rn -- $'\x1eE\x1f'$_hsh_k$'\x1f'${(P)_hsh_k}
    done
  } >| $HSH_BRIDGE_OUT
}
TRAPEXIT() { _hsh_back }
$_hsh_func "$@"
