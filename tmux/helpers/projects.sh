#!/usr/bin/env bash
#
# Lists the git repositories under a directory, one "<path> <label>" per line.
#
# Scanning is slow, so the list is cached: the picker opens on the cached list
# and swaps in the fresh one as soon as the scan is done.
#
# Usage:
#   projects.sh list <dir>     print the cached list, scanning only if there is none
#   projects.sh refresh <dir>  scan again, update the cache and print the new list
#

cmd=$1 src=$2

formatter="$(dirname "${BASH_SOURCE[0]}")/project_formatter.awk"
cache_file="${XDG_CACHE_HOME:-$HOME/.cache}/ggsh/projects"

# Writes to a temp file first, so readers never see a partial list
_scan() {
  # Not local: the EXIT trap runs after the function has returned
  mkdir -p "$(dirname "$cache_file")" && tmp=$(mktemp "$cache_file.XXXXXX") || return 1
  trap 'rm -f "$tmp"' EXIT

  find "$src" -type d -exec [ -e '{}/.git' ] ';' -prune -print 2>/dev/null |
    awk -v prefix="$src" -f "$formatter" > "$tmp" &&
    mv "$tmp" "$cache_file"
}

# Closing the picker kills its child processes: scan in a separate process group
# (set -m) that ignores hangups, so the cache is updated even if the user has
# already picked a project.
_refresh() {
  set -m
  nohup "${BASH_SOURCE[0]}" _scan "$src" </dev/null >/dev/null 2>&1 &
  # Back to normal at once: on a first run this shares the terminal with fzf, and job
  # control would hand the terminal to the next command, making fzf quit
  set +m
  wait $!
  [[ -f "$cache_file" ]] && cat "$cache_file"
}

if [[ ! -d "$src" ]]; then
  echo "usage: $(basename "$0") list|refresh <existing directory>" >&2
  exit 2
fi

case "$cmd" in
  list)
    if [[ -s "$cache_file" ]]; then cat "$cache_file"; else _refresh; fi
    ;;
  refresh)
    _refresh
    ;;
  _scan)
    _scan
    ;;
  *)
    echo "usage: $(basename "$0") list|refresh <existing directory>" >&2
    exit 2
    ;;
esac
