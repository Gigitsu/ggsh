#
# Configure completion
#
# Authors
#   Gigitsu <luigi.clemente@gsquare.it>
#

#--- Options

setopt COMPLETE_IN_WORD     # Complete from both ends of a word.
setopt ALWAYS_TO_END        # Move cursor to the end of a completed word.
setopt PATH_DIRS            # Perform path search even on command names with slashes.
setopt AUTO_MENU            # Show completion menu on a successive tab press.
setopt AUTO_LIST            # Automatically list choices on ambiguous completion.
setopt AUTO_PARAM_SLASH     # If completed parameter is a directory, add a trailing slash.
setopt EXTENDED_GLOB        # Needed for file modification glob modifiers with compinit.

unsetopt MENU_COMPLETE      # Do not autoselect the first completion entry.
unsetopt FLOW_CONTROL       # Disable start/stop characters in shell editor.
unsetopt NOMATCH            # Pass unmatched patterns as they are, e.g. `git show HEAD^`.

#--- Variables

# Standard style used by default for 'list-colors'
LS_COLORS=${LS_COLORS:-'di=34:ln=35:so=32:pi=33:ex=31:bd=36;01:cd=33;01:su=31;40;07:sg=36;40;07:tw=32;40;07:ow=33;40;07:'}

# Custom fpath

fpath=($HOME/.cache/ggsh/share/site-functions $fpath)

#--- Functions

# Human-readably notifying the user of these insecurities.
function handle_completion_insecurities() {
  # List of the absolute paths of all unique insecure directories, split on
  # newline from compaudit()'s output resembling:
  #
  #     There are insecure directories:
  #     /usr/share/zsh/site-functions
  #     /usr/share/zsh/5.0.6/functions
  #     /usr/share/zsh
  #     /usr/share/zsh/5.0.6
  #
  # Since the ignorable first line is printed to stderr and thus not captured,
  # stderr is squelched to prevent this output from leaking to the user.
  local -aU insecure_dirs
  insecure_dirs=( ${(f@):-"$(compaudit 2>/dev/null)"} )

  # If no such directories exist, get us out of here.
  [[ -z "${insecure_dirs}" ]] && return

  # List ownership and permissions of all insecure directories.
  print -u2 -r -- "Insecure completion-dependent directories detected:"

  ls -ld "${(@)insecure_dirs}" >&2

  print -u2 -rl -- \
    'For safety, we will not load completions from these directories until' \
    'you fix their permissions and ownership and restart zsh.' \
    'See the above list for directories with group or other writability.' \
    '' \
    'To fix your permissions you can do so by disabling' \
    'the write permission of "group" and "others" and making sure that the' \
    'owner of these directories is either root or your current user.' \
    'The following command may help:' \
    '    compaudit | xargs chmod g-w,o-w'
}

function generate_compdump() {
  # Load and initialize the completion system ignoring insecure directories with a
  # cache time of 20 hours, so it should almost always regenerate the first time a
  # shell is opened each day.
  local zcompdump_refresh zcompdump_path 
  
  # Construct zcompdump Gigish metadata
  zcompdump_path="$HOME/.cache/ggsh/zcompdump"
  
  # On slow systems, checking the cached .zcompdump file to see if it must be
  # regenerated adds a noticable delay to zsh startup.  This little hack restricts
  # it to once a day.
  #
  # The globbing is a little complicated here:
  # - '#q' is an explicit glob qualifier that makes globbing work within zsh's [[ ]] construct.
  # - 'N' makes the glob pattern evaluate to nothing when it doesn't match (rather than throw a globbing error)
  # - 'mh-20' matches files (or directories or whatever) modified in the last 20 hours.
  #
  # A site-functions directory newer than the dump means that completions were added
  # or removed, so the dump is checked again regardless of its age.
  local -a newer_dirs=( ${^fpath}(N-/e['[[ $REPLY -nt $zcompdump_path ]]']) )

  # Directories removed from fpath, or added with an old modification time as package
  # managers do, are not newer than the dump, so also compare fpath with the one used for it.
  local current_fpath="$fpath" dumped_fpath
  [[ -r $zcompdump_path.fpath ]] && IFS= read -r dumped_fpath < "$zcompdump_path.fpath"

  if [[ $zcompdump_path(#qNmh-20) ]] && (( ! $#newer_dirs )) && [[ $current_fpath == $dumped_fpath ]]; then
    # The -C flag bypasses both the check for rebuilding the dump file and the
    # usual call to compaudit and it implies -i flag
    compinit -C -d "$zcompdump_path"
  else
    mkdir -p "$zcompdump_path:h"

    # The audit is slow, so warn about insecure directories only when it is needed.
    handle_completion_insecurities

    # Given an existing dump, compinit rebuilds it only if the number of completion files
    # has changed, missing those renamed or edited. Remove it to always rebuild.
    command rm -f -- "$zcompdump_path" "$zcompdump_path.zwc"
    compinit -i -d "$zcompdump_path"
    print -r -- "$current_fpath" >| "$zcompdump_path.fpath"
  fi
  
  # Execute code that does not affect the current session in the background.
  {
    # Compile the completion dump to increase startup speed.
    if [[ -s "$zcompdump_path" && (! -s "${zcompdump_path}.zwc" || "$zcompdump_path" -nt "${zcompdump_path}.zwc") ]]; then
      zcompile "$zcompdump_path"
    fi
  } &!
}

# Complete aliases, one per line, along with their expansion.
function _ggsh_described_aliases() {
  local -a names=( ${(ko)aliases} ) lines
  local -i width=${#${(O@)names//?/x}[1]}
  local -i columns=COLUMNS-1
  local name line

  # Lines are padded to list one alias per row, which fzf-tab does by itself.
  (( IN_FZF_TAB )) && columns=0

  for name in $names; do
    line="${(r:width:)name}  -- ${aliases[$name]//$'\n'/ }"
    (( columns )) && line=${(r:columns:)line}
    lines+=( "$line" )
  done

  compadd "$@" -Q -l -d lines -a names
}

# Set `reply` to the known hosts, as expected by the evaluated `hosts` style.
function _ggsh_hosts() {
  emulate -L zsh
  setopt EXTENDED_GLOB

  local file
  local -a lines
  typeset -ga reply=()

  for file in {/etc/ssh/ssh_,$HOME/.ssh/}known_hosts{,2}(N-r); do
    # Skip comments, hashed hosts and @markers; turn `[host]:port` into `host`.
    lines=( ${${(f)"$(<$file)"}:#[#|@]*} )
    reply+=( ${(s:,:)${(j:,:)${lines%%[[:space:]]*}}} )
  done
  reply=( ${${${reply:#*[*?!]*}#\[}%%\]*} )

  [[ -r /etc/hosts ]] && reply+=( ${=${(f)"$(</etc/hosts)"}%%\#*} )
  # Skip patterns, they are not names one can connect to.
  [[ -r $HOME/.ssh/config ]] && reply+=( ${${=${(M)${(f)"$(<$HOME/.ssh/config)"}:#(#i)[[:space:]]#host[[:space:]=]*}##[[:space:]]#[^[:space:]=]##[[:space:]=]##}:#*[*?!]*} )
  reply=( ${(u)reply} )
}

#--- Initialization

autoload -Uz compaudit compinit

# Generates compdump to speed up shell start-up
generate_compdump

# Replay the calls recorded by the compdef-queue plugin, now that compdef is available.
() {
  local call
  for call in $_ggsh_compdef_queue; do
    compdef "${(@Q)${(z)call}}"
  done
  unset _ggsh_compdef_queue
}

# Show what each alias expands to when completing command names. Zsh has no style
# for this, so replace the aliases entry of its own `_command_names`; if that entry
# ever changes upstream, the plain list of names is shown instead.
autoload -Uz +X _command_names
functions[_command_names]=${functions[_command_names]/compadd -Qk aliases/_ggsh_described_aliases}

#--- Key bindings

# Move backwards through the completion menu with Shift+Tab.
zmodload zsh/complist
bindkey -M menuselect '^[[Z' reverse-menu-complete

#-- Styles

# Defaults.
zstyle ':completion:*:default' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*:default' list-prompt '%S%M matches%s'

# Use caching to make completion for commands such as dpkg and apt usable.
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "$HOME/.cache/ggsh/zcompcache"

# Match case-insensitively, then also partial words, then also substrings. The `+`
# adds each matcher to the previous ones, so that they all ignore case.
zstyle ':completion:*' matcher-list 'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' '+r:|[._-]=* r:|=*' '+l:|=* r:|=*'

# Group matches and describe.
zstyle ':completion:*:*:*:*:*' menu select
zstyle ':completion:*:matches' group 'yes'
zstyle ':completion:*:options' description 'yes'
zstyle ':completion:*:options' auto-description '%d'
zstyle ':completion:*:corrections' format ' %F{green}-- %d (errors: %e) --%f'
zstyle ':completion:*:descriptions' format ' %F{yellow}-- %d --%f'
zstyle ':completion:*:messages' format ' %F{purple} -- %d --%f'
zstyle ':completion:*:warnings' format ' %F{red}-- no matches found --%f'
zstyle ':completion:*' format ' %F{yellow}-- %d --%f'
zstyle ':completion:*' group-name ''
zstyle ':completion:*' verbose yes

# Fuzzy match mistyped completions.
zstyle ':completion:*' completer _complete _match _ignored _approximate
zstyle ':completion:*:match:*' original only

# Increase the number of errors based on the length of the typed word. But make
# sure to cap (at 7) the max-errors to avoid hanging.
zstyle -e ':completion:*:approximate:*' max-errors 'reply=($((($#PREFIX+$#SUFFIX)/3>7?7:($#PREFIX+$#SUFFIX)/3))numeric)'

# Don't complete unavailable commands.
zstyle ':completion:*:functions' ignored-patterns '(_*|pre(cmd|exec))'

# Array completion element sorting.
zstyle ':completion:*:*:-subscript-:*' tag-order indexes parameters

# Directories
zstyle ':completion:*:*:cd:*' tag-order local-directories directory-stack path-directories
zstyle ':completion:*:*:cd:*:directory-stack' menu yes select
zstyle ':completion:*:-tilde-:*' group-order 'named-directories' 'path-directories' 'users' 'expand'
zstyle ':completion:*' squeeze-slashes true

# History
zstyle ':completion:*:history-words' stop yes
zstyle ':completion:*:history-words' remove-all-dups yes
zstyle ':completion:*:history-words' list false
zstyle ':completion:*:history-words' menu yes

# Environment Variables
zstyle ':completion::*:(-command-|export):*' fake-parameters ${${${_comps[(I)-value-*]#*,}%%,*}:#-*-}

zstyle -e ':completion:*:hosts' hosts _ggsh_hosts

# Don't complete system users, that is those with an ID below 1000, except for root...
zstyle -e ':completion:*:*:*:users' ignored-patterns 'reply=(
  ${${${(M)${(f)"$(</etc/passwd)"}:#[^:]##:[^:]#:([0-9](#c1,3)|65534|-*):*}%%:*}:#(root|$USER)} "_*"
)'

# ... unless nothing else matches.
zstyle '*' single-ignored show

# Ignore multiple entries.
zstyle ':completion:*:(rm|kill|diff):*' ignore-line other
zstyle ':completion:*:rm:*' file-patterns '*:all-files'

# Kill
zstyle ':completion:*:*:*:*:processes' command 'ps -u $LOGNAME -o pid,user,command -w'
zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#) ([0-9a-z-]#)*=01;36=0=01'
zstyle ':completion:*:*:kill:*' menu yes select
zstyle ':completion:*:*:kill:*' force-list always
zstyle ':completion:*:*:kill:*' insert-ids single

# Man
zstyle ':completion:*:manuals' separate-sections true
zstyle ':completion:*:manuals.(^1*)' insert-sections true

# SSH/SCP/RSYNC
zstyle ':completion:*:(ssh|scp|rsync):*' tag-order 'hosts:-host:host hosts:-domain:domain hosts:-ipaddr:ip\ address *'
zstyle ':completion:*:(scp|rsync):*' group-order users files all-files hosts-domain hosts-host hosts-ipaddr
zstyle ':completion:*:ssh:*' group-order users hosts-domain hosts-host hosts-ipaddr
zstyle ':completion:*:(ssh|scp|rsync):*:hosts-host' ignored-patterns '*(.|:)*' loopback ip6-loopback localhost ip6-localhost broadcasthost
zstyle ':completion:*:(ssh|scp|rsync):*:hosts-domain' ignored-patterns '<->.<->.<->.<->' '^[-[:alnum:]]##(.[-[:alnum:]]##)##' '*@*'
zstyle ':completion:*:(ssh|scp|rsync):*:hosts-ipaddr' ignored-patterns '^(<->.<->.<->.<->|(|::)([[:xdigit:].]##:(#c,2))##(|%*))' '127.0.0.<->' '255.255.255.255' '::1' 'fe80::*'

unset -f handle_completion_insecurities generate_compdump
