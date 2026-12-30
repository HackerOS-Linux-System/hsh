# Silnik edycji linii hsh: prawdziwy ZLE zsh (wtyczki, motywy, uzupełnienia),
# a każde polecenie wykonuje hsh. Rozmowa: fd 30 (do hsh) i fd 31 (od hsh).
setopt no_bang_hist ignore_eof interactive_comments no_beep hist_ignore_space hist_ignore_dups
typeset -g _hsh_status=0 _hsh_more=0 _hsh_mine= _hsh_ps= _hsh_rps=
typeset -ga _hsh_cand _hsh_desc
ZSH_CACHE_DIR=$ZDOTDIR/cache
[[ -d $ZSH_CACHE_DIR ]] || mkdir -p $ZSH_CACHE_DIR
fpath=(${(f)HSH_ENG_FPATH} $fpath)

HISTFILE= SAVEHIST=0 HISTSIZE=10000
if [[ -r $HSH_ENG_HIST ]]; then
  for _hsh_l in ${(f)"$(tail -n 5000 -- $HSH_ENG_HIST)"}; do print -sr -- "${_hsh_l#*$'\t'}"; done
  unset _hsh_l
fi

if [[ $HSH_ENG_VI == 1 ]]; then bindkey -v; else bindkey -e; fi
zmodload zsh/complist
autoload -Uz compinit add-zsh-hook add-zle-hook-widget colors is-at-least vcs_info
colors
compinit -u -d $ZSH_CACHE_DIR/zcompdump
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list '' 'm:{a-z}={A-Z}'

_hsh_ask() {
  print -rn -u 30 -- "$1"$'\x1e'
  local _hsh_reply
  IFS= read -r -u 31 -d $'\x1e' _hsh_reply || builtin exit 3
  eval "$_hsh_reply"
}
_hsh_ret() { return $_hsh_status }

# linia `_hsh_ret` tylko przenosi kod wyjścia do motywu - zdejmujemy ją z ekranu
_hsh_preexec() { [[ $1 == ' _hsh_ret' ]] && print -n $'\e[1A\r\e[2K' }
_hsh_precmd() {
  if [[ -z $HSH_ENG_THEME ]]; then
    PROMPT=$_hsh_mine
  elif [[ -z $PROMPT ]]; then
    PROMPT=$_hsh_ps RPROMPT=$_hsh_rps
  fi
}
preexec_functions=(_hsh_preexec)
precmd_functions=(_hsh_precmd)

_hsh_accept() {
  local line=$BUFFER
  _hsh_more=0
  [[ -n $line ]] && _hsh_ask "C"$'\x1f'"$line"
  if (( _hsh_more )); then LBUFFER+=$'\n'; return; fi
  CURSOR=$#BUFFER
  POSTDISPLAY=
  zle -R
  zle -I
  if [[ -n $line && ! ( $HSH_ENG_IGNORE_SPACE == 1 && $line == ' '* ) ]]; then print -sr -- "$line"; fi
  _hsh_ask "R"$'\x1f'"$PWD"$'\x1f'"$line"
  _hsh_ps=$PROMPT _hsh_rps=$RPROMPT
  PROMPT= RPROMPT=
  BUFFER=' _hsh_ret'
  zle .accept-line
}
zle -N accept-line _hsh_accept

_hsh_eof() {
  if [[ -n $BUFFER ]]; then zle delete-char-or-list; return; fi
  zle -I
  print -rn -u 30 -- "D"$'\x1e'
  builtin exit 0
}
zle -N _hsh_eof
bindkey '^D' _hsh_eof

# uzupełnienia, które zna tylko hsh (hacker, hpm, hsh-store...)
_hsh_ext() {
  _hsh_cand=() _hsh_desc=()
  _hsh_ask "T"$'\x1f'"$LBUFFER"
  (( $#_hsh_cand )) && compadd -l -d _hsh_desc -a _hsh_cand
}
compdef _hsh_ext hacker hpm hsh-store hsh-theme podman flatpak z

# wtyczki (podświetlanie składni musi być ostatnie - hsh tak układa listę)
if [[ -n $HSH_ENG_OMZ ]]; then
  ZSH=$HSH_ENG_OMZ
  for _hsh_f in $ZSH/lib/*.zsh(N); do source $_hsh_f; done
fi
for _hsh_f in ${(f)HSH_ENG_PLUGINS}; do source $_hsh_f; done
[[ -n $HSH_ENG_THEME ]] && { setopt prompt_subst; source $HSH_ENG_THEME }
unset _hsh_f

_hsh_ask "H"$'\x1f'"$PWD"
