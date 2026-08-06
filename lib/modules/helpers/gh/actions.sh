#!/usr/bin/env bash

# Converts gh's verbose timeago strings (e.g. "about 4 minutes ago") to compact
# equivalents (e.g. "4m"). Piped over the full menu output so the substitutions
# only affect data rows — the header contains no time strings.
#
# Why sed instead of a "proper" relative-time tool:
#   gh's only relative-time template function is `timeago`, which always produces
#   verbose English strings. There is no built-in short format. The alternatives
#   are: (a) switch to `timefmt` for absolute timestamps (loses relative context),
#   or (b) compute relative time via shell arithmetic / a scripting language
#   one-liner (more code, same result). sed pattern-matching on a known, stable
#   set of strings is the lightest option with no extra dependencies.
#
# Tradeoff: if gh ever changes its `timeago` output format this function silently
# stops abbreviating (falls back to the full string) rather than breaking.
gf_shorten_timeago() {
  sed \
    -e 's/less than a minute ago/now/g' \
    -e 's/about a minute ago/1m/g' \
    -e 's/a minute ago/1m/g' \
    -e 's/about \([0-9]*\) minutes ago/\1m/g' \
    -e 's/\([0-9]*\) minutes ago/\1m/g' \
    -e 's/about an hour ago/1h/g' \
    -e 's/an hour ago/1h/g' \
    -e 's/about \([0-9]*\) hours ago/\1h/g' \
    -e 's/\([0-9]*\) hours ago/\1h/g' \
    -e 's/about a day ago/1d/g' \
    -e 's/a day ago/1d/g' \
    -e 's/about \([0-9]*\) days ago/\1d/g' \
    -e 's/\([0-9]*\) days ago/\1d/g' \
    -e 's/about a month ago/1mo/g' \
    -e 's/a month ago/1mo/g' \
    -e 's/about \([0-9]*\) months ago/\1mo/g' \
    -e 's/\([0-9]*\) months ago/\1mo/g' \
    -e 's/about a year ago/1y/g' \
    -e 's/a year ago/1y/g' \
    -e 's/about \([0-9]*\) years ago/\1y/g' \
    -e 's/\([0-9]*\) years ago/\1y/g'
}

gf_helper_actions_menu_content() {
  gf_command_with_header 2 gh run list --limit "$GF_GH_ACTIONS_LIMIT" --json databaseId,status,conclusion,displayTitle,headBranch,workflowName,updatedAt --template "$GF_GH_ACTIONS_FORMAT" \
    | gf_shorten_timeago
}

gf_helper_actions_preview_content() {
  if [ -n "$1" ]; then
    CLICOLOR_FORCE=1 gh run view "$1"
  fi
}

gf_helper_actions_log() {
  if [ -n "$1" ]; then
    if command -v lnav &>/dev/null; then
      gh run view --log "$1" | lnav
    else
      gh run view --log "$1" | less -R
    fi
  fi
}

gf_helper_actions_watch() {
  if [ -n "$1" ]; then
    gh run watch "$1"
  fi
}

gf_helper_actions_web() {
  if [ -n "$1" ]; then
    gh run view --web "$1"
  fi
}

gf_helper_actions_jobs_menu_content() {
  gf_command_with_header 2 gh run view "$1" --json jobs --template "$GF_GH_ACTIONS_JOBS_FORMAT"
}

gf_helper_actions_jobs_preview_content() {
  if [ -n "$1" ]; then
    # gh run watch has no --job equivalent; show once and let fzf re-invoke on selection change
    CLICOLOR_FORCE=1 gh run view --job="$1"  # gh strips ANSI colors when stdout is not a TTY (e.g. fzf preview pipe); CLICOLOR_FORCE=1 overrides that
  fi
}

gf_helper_actions_job_log() {
  if [ -n "$1" ]; then
    if command -v lnav &>/dev/null; then
      gh run view --log --job="$1" | lnav
    else
      gh run view --log --job="$1" | less -R
    fi
  fi
}

# Polls job logs for an in-progress job, streaming only new lines to less +F.
#
# gh has no native streaming log command for individual jobs — `gh run view --log`
# is a snapshot that exits immediately. This function polls every 3 seconds,
# tracks the line count from the previous fetch, and writes only new lines into
# the pipe so less (in follow mode) scrolls them in as they arrive.
# Polling stops once the job leaves in_progress status.
gf_helper_actions_job_log_follow() {
  if [ -n "$1" ]; then
    local job_id="$1"
    local prev_lines=0
    (
      while true; do
        local output
        output="$(gh run view --log --job="$job_id" 2>/dev/null)"
        local total_lines
        total_lines="$(printf '%s\n' "$output" | wc -l)"
        if [ "$total_lines" -gt "$prev_lines" ]; then
          printf '%s\n' "$output" | tail -n +"$((prev_lines + 1))"
        fi
        prev_lines="$total_lines"
        local status
        status="$(gh api "repos/{owner}/{repo}/actions/jobs/$job_id" --jq '.status' 2>/dev/null)"
        [ "$status" != "in_progress" ] && break
        sleep 3
      done
    ) | if command -v lnav &>/dev/null; then lnav; else less -R +F; fi
  fi
}

gf_helper_actions_job_web() {
  if [ -n "$1" ]; then
    gh run view --job="$1" --web
  fi
}
