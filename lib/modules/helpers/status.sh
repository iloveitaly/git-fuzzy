#!/usr/bin/env bash

GF_STATUS_DIRECTORY_PREVIEW_COMMAND='ls -l --color=always'
if type eza >/dev/null 2>&1; then
  GF_STATUS_DIRECTORY_PREVIEW_COMMAND='eza -l --color=always'
elif type exa >/dev/null 2>&1; then
  GF_STATUS_DIRECTORY_PREVIEW_COMMAND='exa -l --color=always'
elif type lsd >/dev/null 2>&1; then
  GF_STATUS_DIRECTORY_PREVIEW_COMMAND='lsd -l --color=always'
fi

GF_STATUS_FILE_PREVIEW_COMMAND='cat'
if type bat >/dev/null 2>&1; then
  GF_STATUS_FILE_PREVIEW_COMMAND='bat --color=always'
fi

gf_helper_status_preview_content() {
  STATUS_CODE="$1"
  FILE_PATH="$2"
  RENAMED_FILE_PATH="$3"

  gf_preview_shortcuts_header_with_inspect

  # NB: git status will quote paths with whitespace. currently that's not supported

  if [ "??" = "$STATUS_CODE" ]; then
    # new files/dirs get special treatment since `git diff` won't handle them
    if [ -d "$FILE_PATH" ]; then
      # shellcheck disable=2086
      gf_command_with_header 2 $GF_STATUS_DIRECTORY_PREVIEW_COMMAND "$FILE_PATH"
    else
      # shellcheck disable=2086
      gf_command_with_header 2 $GF_STATUS_FILE_PREVIEW_COMMAND "$FILE_PATH"
    fi
  elif [ ! -e "$FILE_PATH" ] && [ -n "$RENAMED_FILE_PATH" ]; then
    gf_git_command_with_header 1 diff HEAD -M -- "$FILE_PATH" "$RENAMED_FILE_PATH" | gf_diff_renderer
  else
    gf_git_command_with_header 1 diff HEAD -M -- "$FILE_PATH" | gf_diff_renderer
  fi
}

# Full-screen pager view of a file's diff, invoked from the inspect keybind.
gf_helper_status_inspect_pager() {
  gf_helper_inspect_pager
}

gf_helper_status_diff_renderer() {
  gf_helper_inspect_diff_renderer
}

gf_helper_status_diff() {
  STATUS_CODE="$1"
  FILE_PATH="$2"
  RENAMED_FILE_PATH="$3"

  # Trap Ctrl-C so it returns to fzf instead of killing git-fuzzy
  trap 'exit 0' INT

  if [ "??" = "$STATUS_CODE" ]; then
    # new files/dirs
    if [ -d "$FILE_PATH" ]; then
      # shellcheck disable=2086
      $GF_STATUS_DIRECTORY_PREVIEW_COMMAND "$FILE_PATH" | gf_helper_status_inspect_pager
    else
      # shellcheck disable=2086
      $GF_STATUS_FILE_PREVIEW_COMMAND "$FILE_PATH" | gf_helper_status_inspect_pager
    fi
  elif [ ! -e "$FILE_PATH" ] && [ -n "$RENAMED_FILE_PATH" ]; then
    git --no-pager -c color.ui=always \
      diff HEAD -M -- "$FILE_PATH" "$RENAMED_FILE_PATH" |
      gf_helper_status_diff_renderer |
      gf_helper_status_inspect_pager
  else
    git --no-pager -c color.ui=always \
      diff HEAD -M -- "$FILE_PATH" |
      gf_helper_status_diff_renderer |
      gf_helper_status_inspect_pager
  fi
}

gf_helper_status_menu_content() {
  gf_git_command_with_header 2 status --short
}

gf_helper_status_valid_port() {
  case "$1" in
    ''|*[!0-9]*)
      return 1
      ;;
  esac
}

gf_helper_status_fzf_post() {
  local port="$1"
  local action="$2"

  gf_helper_status_valid_port "$port" || return
  curl -fsS -XPOST "localhost:$port" --data-binary "$action" > /dev/null 2>&1
}

gf_helper_status_add() {
  local paths
  paths=$(echo "$@" | sed 's/[^ ]* -> //g')
  gf_command_logged git add -- $paths
}

gf_helper_status_amend() {
  gf_command_logged git commit --amend --reuse-message=HEAD
}

gf_helper_status_add_patch() {
  if [ "$#" = 0 ]; then
    gf_log_error 'tried to git add --patch with no file(s)'
  else
    gf_interactive_command_logged git add --patch -- "$@" < /dev/tty
  fi

  # if there's more to commit, loop right back into the status view
  if [ -n "$(git status -s)" ]; then
    gf_interactive_command_logged git fuzzy status
  fi
}

gf_helper_status_reset() {
  local paths
  paths=$(echo "$@" | sed 's/[^ ]* -> //g')
  gf_command_logged git reset -- $paths
}

gf_helper_status_discard() {
  if [ "$#" = 0 ]; then
    gf_log_error 'tried to CHECKOUT in status with no file(s)'
  else
    local paths
    paths=$(echo "$@" | sed 's/[^ ]* -> //g')
    if git ls-files --error-unmatch "${paths%% *}" > /dev/null 2>&1; then
      gf_command_logged git checkout HEAD -- $paths
    else
      gf_command_logged rm -rf $paths
    fi
  fi
}

gf_helper_status_edit() {
  if [ "$#" = 0 ]; then
    gf_log_error 'tried to EDIT in status with no file(s)'
  else
    # shellcheck disable=2086
    gf_interactive_command_logged "$EDITOR" $GF_EDITOR_ARGS "$@" < /dev/tty
  fi
}

gf_helper_status_commit() {
  # shellcheck disable=2086
  gf_interactive_command_logged git commit

  # if there's more to commit, loop right back into the status view
  if [ -n "$(git status -s)" ]; then
    gf_interactive_command_logged git fuzzy status
  fi
}

_GF_STATUS_WATCH_PIDS=()
_GF_STATUS_WATCH_FIFO=""

gf_status_watch_cleanup() {
  local pid
  if [ "${#_GF_STATUS_WATCH_PIDS[@]}" -gt 0 ]; then
    for pid in "${_GF_STATUS_WATCH_PIDS[@]}"; do
      kill "$pid" 2>/dev/null || true
    done
    _GF_STATUS_WATCH_PIDS=()
  fi
  exec 3>&- 2>/dev/null || true
  if [ -n "$_GF_STATUS_WATCH_FIFO" ]; then
    rm -f "$_GF_STATUS_WATCH_FIFO"
    _GF_STATUS_WATCH_FIFO=""
  fi
}

gf_status_watch_any_alive() {
  local pid
  for pid in "${_GF_STATUS_WATCH_PIDS[@]}"; do
    if kill -0 "$pid" 2>/dev/null; then
      return 0
    fi
  done
  return 1
}

gf_helper_status_fzf_alive() {
  local port="$1"
  local fzf_pid="$2"

  if [ -n "$fzf_pid" ]; then
    case "$fzf_pid" in
      *[!0-9]*) ;;
      *)
        kill -0 "$fzf_pid" 2>/dev/null
        return
        ;;
    esac
  fi

  gf_helper_status_valid_port "$port" || return 1
  curl -fsS --max-time 1 "http://localhost:$port" > /dev/null 2>&1
}

gf_status_watch_escape_ere() {
  printf '%s' "$1" | sed 's/[][\.^$*+?(){}|]/\\&/g'
}

gf_helper_status_watch() {
  local port="$1"
  local fzf_pid="${2:-}"
  local debounce="${GF_STATUS_WATCH_DEBOUNCE:-0.5}"
  local poll_interval="${GF_STATUS_WATCH_POLL:-2}"

  if [ "${GF_STATUS_WATCH}" = "0" ]; then
    return
  fi

  gf_helper_status_valid_port "$port" || return

  local has_fswatch=0
  local has_inotifywait=0
  if type fswatch > /dev/null 2>&1; then
    has_fswatch=1
  elif type inotifywait > /dev/null 2>&1; then
    has_inotifywait=1
  else
    return
  fi

  local git_root
  git_root="$(git rev-parse --show-toplevel)" || return

  local git_dir
  git_dir="$(git -C "$git_root" rev-parse --git-dir)" || return
  case "$git_dir" in
    /*) ;;
    *) git_dir="$git_root/$git_dir" ;;
  esac

  local git_common_dir
  git_common_dir="$(git -C "$git_root" rev-parse --git-common-dir 2>/dev/null || printf '%s' "$git_dir")"
  case "$git_common_dir" in
    /*) ;;
    *) git_common_dir="$git_root/$git_common_dir" ;;
  esac

  local temp_dir="${TMPDIR:-/tmp}"
  local user_id="${UID:-$(id -u)}"
  local runtime_dir="${temp_dir%/}/git-fuzzy-$user_id"
  mkdir -p "$runtime_dir" || return
  chmod 700 "$runtime_dir" || return

  # use a FIFO on fd 3 instead of a pipeline so watcher PIDs stay in this shell and are killed on exit
  _GF_STATUS_WATCH_FIFO="$runtime_dir/status-watch-${port}-$$"
  mkfifo "$_GF_STATUS_WATCH_FIFO" || return
  trap 'gf_status_watch_cleanup' EXIT
  trap 'exit 0' INT TERM HUP
  exec 3<>"$_GF_STATUS_WATCH_FIFO"
  rm -f "$_GF_STATUS_WATCH_FIFO"
  _GF_STATUS_WATCH_FIFO=""

  local drain_timeout="$debounce"
  local rel_dir

  if [ "$has_fswatch" = "1" ]; then
    drain_timeout="0.05"
    local fswatch_args=(-E --latency "$debounce" --exclude '/\.git(/|$)')
    while IFS= read -r -d '' rel_dir; do
      case "$rel_dir" in
        */) fswatch_args+=(--exclude "/$(gf_status_watch_escape_ere "${rel_dir%/}")(/|$)") ;;
      esac
    done < <(git -C "$git_root" ls-files --others --ignored --exclude-standard --directory -z 2>/dev/null)

    fswatch "${fswatch_args[@]}" -r "$git_root" >&3 2>/dev/null &
    _GF_STATUS_WATCH_PIDS+=("$!")

    if [ -d "$git_dir" ]; then
      fswatch --latency "$debounce" --exclude '.*' --include '/index$' --include '/HEAD$' --include '/refs/' -r "$git_dir" >&3 2>/dev/null &
      _GF_STATUS_WATCH_PIDS+=("$!")
    fi
    if [ "$git_common_dir" != "$git_dir" ] && [ -d "$git_common_dir/refs" ]; then
      fswatch --latency "$debounce" --exclude '.*' --include '/refs/' -r "$git_common_dir/refs" >&3 2>/dev/null &
      _GF_STATUS_WATCH_PIDS+=("$!")
    fi
  elif [ "$has_inotifywait" = "1" ]; then
    # inotifywait --exclude still allocates kernel watches; @<path> skips recursing into ignored dirs
    local inotify_args=(-m -r -q --exclude '/\.git(/|$)' -e modify,create,delete,move "$git_root" "@$git_root/.git")
    while IFS= read -r -d '' rel_dir; do
      case "$rel_dir" in
        */) inotify_args+=("@$git_root/${rel_dir%/}") ;;
      esac
    done < <(git -C "$git_root" ls-files --others --ignored --exclude-standard --directory -z 2>/dev/null)

    inotifywait "${inotify_args[@]}" >&3 2>/dev/null &
    _GF_STATUS_WATCH_PIDS+=("$!")

    if [ -d "$git_dir" ]; then
      inotifywait -m -q -e create,move "$git_dir" >&3 2>/dev/null &
      _GF_STATUS_WATCH_PIDS+=("$!")
    fi

    local git_meta_files=()
    if [ -e "$git_dir/index" ]; then
      git_meta_files+=("$git_dir/index")
    fi
    if [ -e "$git_dir/HEAD" ]; then
      git_meta_files+=("$git_dir/HEAD")
    fi
    if [ "${#git_meta_files[@]}" -gt 0 ]; then
      inotifywait -m -q -e modify "${git_meta_files[@]}" >&3 2>/dev/null &
      _GF_STATUS_WATCH_PIDS+=("$!")
    fi

    if [ -d "$git_common_dir/refs" ]; then
      inotifywait -m -r -q -e modify,create,delete,move "$git_common_dir/refs" >&3 2>/dev/null &
      _GF_STATUS_WATCH_PIDS+=("$!")
    fi
  fi

  local reload_action="reload-sync(git fuzzy helper status_menu_content)"

  while true; do
    if IFS= read -r -t "$poll_interval" _ <&3; then
      while IFS= read -r -t "$drain_timeout" _ <&3; do :; done
      gf_helper_status_fzf_post "$port" "$reload_action" || break
    else
      gf_helper_status_fzf_alive "$port" "$fzf_pid" || break
      gf_status_watch_any_alive || break
    fi
  done

  gf_status_watch_cleanup
}
