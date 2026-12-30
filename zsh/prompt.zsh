# hsh: rysuje prompt motywem zsh. $1 = plik motywu, $2 = katalog, $3 = kod ostatniego polecenia
_hsh_file=$1
_hsh_dir=$2
_hsh_st=$3
setopt promptsubst
autoload -Uz colors add-zsh-hook vcs_info is-at-least; colors
zle() { return 0 }
bindkey() { return 0 }
compdef() { return 0 }
zstyle ':omz:alpha:lib:git' async-prompt no
if [[ -n $ZSH && -d $ZSH/lib ]]; then
  for _hsh_k in async_prompt git theme-and-appearance prompt_info_functions spectrum nvm; do
    [[ -r $ZSH/lib/$_hsh_k.zsh ]] && source $ZSH/lib/$_hsh_k.zsh
  done
fi
PROMPT='%~ %# '
fpath=($_hsh_dir $_hsh_dir/functions $fpath)
source $_hsh_file >/dev/null 2>&1 </dev/null
_hsh_status() { return $_hsh_st }
for _hsh_k in $precmd_functions; do _hsh_status; $_hsh_k >/dev/null 2>&1; done
if (( $+functions[precmd] )); then _hsh_status; precmd >/dev/null 2>&1; fi
_hsh_status
_hsh_out=${(e)PROMPT}
_hsh_status
print -rn -- "${(%%)_hsh_out}"
