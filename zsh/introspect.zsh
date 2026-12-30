# hsh: co wtyczka zsh dodaje do powłoki. $1 = plik, $2 = katalog
emulate -R zsh
_hsh_file=$1
_hsh_dir=$2
typeset -g _hsh_widgets=0
zle() { [[ $1 == -N ]] && (( _hsh_widgets++ )); return 0 }
bindkey() { return 0 }
compdef() { return 0 }
zstyle() { return 0 }
autoload -Uz colors add-zsh-hook is-at-least 2>/dev/null
colors 2>/dev/null
if [[ $_hsh_file == */plugins/* && -r ${_hsh_file%/plugins/*}/lib/git.zsh ]]; then
  ZSH=${_hsh_file%/plugins/*}
  for _hsh_k in $ZSH/lib/{async_prompt,functions,git}.zsh(N); do source $_hsh_k; done
fi
typeset -A _hsh_fn _hsh_al _hsh_env
for _hsh_k in ${(k)functions}; do _hsh_fn[$_hsh_k]=1; done
for _hsh_k in ${(k)aliases}; do _hsh_al[$_hsh_k]=$aliases[$_hsh_k]; done
for _hsh_k in ${(k)parameters[(R)*export*]}; do _hsh_env[$_hsh_k]=${(P)_hsh_k}; done
_hsh_path=("${path[@]}")
ZSH_CACHE_DIR=${TMPDIR:-/tmp}
fpath=($_hsh_dir $_hsh_dir/functions $fpath)
source $_hsh_file >/dev/null 2>&1 </dev/null || print -rn -- $'\x1eX\x1fplik zgłosił błąd przy ładowaniu'
for _hsh_k in ${(k)aliases}; do
  [[ $_hsh_al[$_hsh_k] == $aliases[$_hsh_k] ]] || print -rn -- $'\x1eA\x1f'$_hsh_k$'\x1f'$aliases[$_hsh_k]
done
for _hsh_k in ${(ko)functions}; do
  [[ -n $_hsh_fn[$_hsh_k] || $_hsh_k == [_.+-]* ]] && continue
  print -rn -- $'\x1eF\x1f'$_hsh_k
done
# funkcje z bibliotek frameworka, których wołają aliasy (np. $(git_current_branch))
for _hsh_k in ${(k)_hsh_fn}; do
  [[ $_hsh_k == [_.+-]* ]] && continue
  [[ "${(j: :)aliases}" == *'$('${_hsh_k}[\ \)]* ]] && print -rn -- $'\x1eF\x1f'$_hsh_k
done
# funkcje ładowane leniwie z katalogu functions/
for _hsh_k in $_hsh_dir/functions/*(N.:t); do
  [[ $_hsh_k == _* || $_hsh_k == *.* || -n $functions[$_hsh_k] ]] || print -rn -- $'\x1eF\x1f'$_hsh_k
done
for _hsh_k in ${(k)parameters[(R)*export*]}; do
  [[ $_hsh_k == (PATH|PWD|OLDPWD|SHLVL|_) ]] && continue
  [[ $_hsh_env[$_hsh_k] == ${(P)_hsh_k} ]] || print -rn -- $'\x1eE\x1f'$_hsh_k$'\x1f'${(P)_hsh_k}
done
for _hsh_k in $path; do
  (( ${_hsh_path[(Ie)$_hsh_k]} )) || print -rn -- $'\x1eP\x1f'$_hsh_k
done
for _hsh_k in $chpwd_functions; do print -rn -- $'\x1eH\x1fchpwd\x1f'$_hsh_k; done
for _hsh_k in $precmd_functions; do print -rn -- $'\x1eH\x1fprecmd\x1f'$_hsh_k; done
for _hsh_k in $preexec_functions; do print -rn -- $'\x1eH\x1fpreexec\x1f'$_hsh_k; done
(( _hsh_widgets )) && print -rn -- $'\x1eZ\x1f'$_hsh_widgets
return 0
