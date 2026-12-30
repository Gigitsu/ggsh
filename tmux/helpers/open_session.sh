#!/usr/bin/env bash

trust="$(dirname "${BASH_SOURCE[0]}")/trust.sh"

session_exists() {
  tmux has-session -t "=$1"
  echo $?
}

open_session() {
  local session_path=$1

  # The project list is cached, so it may contain a project that is gone
  if [[ ! -d "$session_path" ]]; then
    [[ -n "$session_path" ]] && tmux display-message "Project not found: $session_path"
    return 1
  fi

  local session_name="$(basename "$session_path" | tr . -)"
  local initialized=$(session_exists $session_name)

  local init_script="${session_path}/.session_init.sh"
  local run_init=false

  # The init script comes from the project repository: only run it once the user
  # has approved it (see trust.sh), so opening a freshly cloned repo is safe.
  # Ask before creating the session, so aborting the prompt leaves nothing behind.
  if [[ $initialized != 0 && -f "$init_script" ]] && "$trust" ask "$init_script"; then
    run_init=true
  fi

  (TMUX='' tmux new-session -Ad -s "$session_name" -c $session_path)

  if $run_init; then
    (SESSION_NAME=$session_name source "$init_script" $session_name)
  fi

  if [[ -z "$TMUX" ]]; then
    tmux attach-session -t "$session_name"
  else
    tmux switch-client -t "$session_name"
  fi
}

open_session "$@"
