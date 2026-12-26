#!/usr/bin/env bash
#
# Approve per-project scripts before the tmux popups run them.
#
# Scripts such as `.session_init.sh` and `local-lazygit.sh` live inside project
# repositories, so a freshly cloned repo could otherwise run arbitrary code the
# first time it is opened. A script runs only once its absolute path and the
# hash of its current content have been approved; editing it revokes approval.
#
# Usage:
#   trust.sh add <script>     approve the script as it is now
#   trust.sh remove <script>  revoke the approval
#   trust.sh check <script>   exit 0 if the script is approved
#   trust.sh ask <script>     like check, but offer to approve the script if it is
#                             not; without a terminal it is left unapproved
#

trust_file="${XDG_CONFIG_HOME:-$HOME/.config}/ggsh/trusted_scripts"

_abspath() {
  printf '%s/%s\n' "$(cd "$(dirname "$1")" && pwd -P)" "$(basename "$1")"
}

_hash() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum < "$1"
  else
    shasum -a 256 < "$1"
  fi | cut -d' ' -f1
}

# Prints the trust file without the entries for the given path
_without() {
  [[ -f "$trust_file" ]] || return 0
  awk -v p="$1" 'substr($0, index($0, " ") + 1) != p' "$trust_file"
}

_check() {
  [[ -f "$trust_file" ]] && grep -qxF "$(_hash "$1") $1" "$trust_file"
}

_add() {
  mkdir -p "$(dirname "$trust_file")" &&
    { _without "$1"; echo "$(_hash "$1") $1"; } > "$trust_file.tmp" &&
    mv "$trust_file.tmp" "$trust_file" &&
    echo "Trusted $1"
}

# Shows the script with control characters escaped, so it cannot hide its content
_view() {
  if command -v less >/dev/null 2>&1; then
    cat -v "$1" | less
  else
    cat -v "$1"
  fi
}

# Talks to the terminal directly: stdin may be redirected (e.g. under xargs)
_ask() {
  local answer
  { : < /dev/tty; } 2>/dev/null || return 1

  {
    printf 'Untrusted script: %q\n' "$1"
    while true; do
      printf '[v]iew  [t]rust and run  [s]kip (default): '
      read -r answer || return 1
      case "$answer" in
        v|V) _view "$1" ;;
        t|T) _add "$1"; return ;;
        s|S|'') return 1 ;;
      esac
    done
  } < /dev/tty > /dev/tty
}

cmd=$1 script=$2

if [[ -z "$script" || ! -f "$script" ]]; then
  echo "usage: $(basename "$0") add|remove|check|ask <existing script>" >&2
  exit 2
fi

path=$(_abspath "$script")

case "$cmd" in
  check)
    _check "$path"
    ;;
  ask)
    _check "$path" || _ask "$path"
    ;;
  add)
    _add "$path"
    ;;
  remove)
    _without "$path" > "$trust_file.tmp" && mv "$trust_file.tmp" "$trust_file"
    echo "Revoked $path"
    ;;
  *)
    echo "usage: $(basename "$0") add|remove|check|ask <existing script>" >&2
    exit 2
    ;;
esac
