#
# Replace the completion menu with fzf, using fzf-tab
#
# Authors
#   Gigitsu <luigi.clemente@gsquare.it>
#

# Check if fzf exists
(( ! $+commands[fzf] )) && return 1

# fzf-tab wraps the completion system, which has to be initialized already
(( ! $+functions[compdef] )) && return 1

#--- Load fzf-tab, unless something else did

if (( ! $+functions[fzf-tab-complete] )); then
  () {
    local dir
    local -a search_dirs=(
      $GGSH_FZF_TAB_DIR
      ${HOMEBREW_PREFIX:-${commands[brew]:+${commands[brew]:h:h}}}/share/fzf-tab
      /usr/share/zsh/plugins/fzf-tab{,-git}
      ${XDG_DATA_HOME:-$HOME/.local/share}/ggsh/fzf-tab
    )

    for dir in $search_dirs; do
      [[ -r $dir/fzf-tab.zsh ]] || continue
      source $dir/fzf-tab.zsh
      return
    done
    return 1
  } || return 1
fi

#--- Styles

# Do not show the menu of zsh, so that fzf-tab can complete the unambiguous prefix. The
# contexts are those used by the completion plugin, broader ones would not override it.
zstyle ':completion:*:*:*:*:*' menu no
zstyle ':completion:*:*:cd:*:directory-stack' menu no
zstyle ':completion:*:*:kill:*' menu no

# Group names are shown by fzf-tab, which does not support colors in them.
zstyle ':completion:*' format '[%d]'
zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':completion:*:corrections' format '[%d (errors: %e)]'

# Use the colors of fzf, but not its other default options, as some break fzf-tab.
zstyle ':fzf-tab:*' fzf-flags ${(M)${(z)FZF_DEFAULT_OPTS}:#--color=*}

# Switch between groups
zstyle ':fzf-tab:*' switch-group '<' '>'

# Preview the content of directories
if (( $+commands[eza] )); then
  zstyle ':fzf-tab:complete:(cd|j|z):*' fzf-preview 'eza -1 --color=always -- $realpath'
else
  zstyle ':fzf-tab:complete:(cd|j|z):*' fzf-preview 'ls -1 -- $realpath'
fi
