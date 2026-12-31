#
# Set fzf common configuration
#
# Authors:
#   Gigitsu <luigi.clemente@gsquare.it>

# Check if fzf exists
(( ! $+commands[fzf] )) && return 1

local _fzf_solarized_dark_theme='--color=fg:#839496,bg:#002b36,hl:#2aa198,fg+:#eee8d5,bg+:#073642,hl+:#268bd2,info:#b58900,prompt:#859900,pointer:#cb4b16,marker:#859900,spinner:#b58900,header:#859900'

#--- Load the key bindings and the completion of fzf

() {
  local dir
  local -a search_dirs=(
    $GGSH_FZF_DIR
    ${HOMEBREW_PREFIX:-${commands[brew]:+${commands[brew]:h:h}}}/opt/fzf/shell
    /usr/share/fzf{,/shell}
    /usr/share/doc/fzf/examples
    $HOME/.fzf/shell
  )

  for dir in $search_dirs; do
    [[ -r $dir/key-bindings.zsh ]] || continue
    source $dir/key-bindings.zsh
    [[ -o interactive && -r $dir/completion.zsh ]] && source $dir/completion.zsh 2> /dev/null
    return
  done
}

if (( $+commands[rg] )); then
  export FZF_DEFAULT_COMMAND='rg --files --hidden --follow --no-ignore-vcs -g "!{node_modules,.git}"'
  export FZF_CTRL_T_COMMAND='rg --files --hidden --follow -g "!{node_modules,.git}"'
fi

export FZF_DEFAULT_OPTS="--height 96% --reverse --bind ctrl-space:preview-down --preview-window bottom,border-horizontal $_fzf_solarized_dark_theme"

if (( $+commands[bat] )); then
  export FZF_CTRL_T_OPTS="$FZF_DEFAULT_OPTS --preview \"bat --color=always --line-range=:500 {}\""
else
  export FZF_CTRL_T_OPTS="$FZF_DEFAULT_OPTS --preview \"cat {}\""
fi
