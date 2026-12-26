#!/usr/bin/env bash
#
# Opens lazygit, or the project's own `local-lazygit.sh` if it has been approved
# (see trust.sh); asks for the approval if it is missing.
#

trust="$(dirname "${BASH_SOURCE[0]}")/trust.sh"
local_script="$PWD/local-lazygit.sh"

if [[ -f "$local_script" ]] && "$trust" ask "$local_script"; then
  exec bash "$local_script"
fi

exec lazygit
