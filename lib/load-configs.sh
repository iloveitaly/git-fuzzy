#!/usr/bin/env bash

# -- Configuring FZF UI: --

if [ -z "$GF_VERTICAL_THRESHOLD" ]; then
  export GF_VERTICAL_THRESHOLD="2.0"
fi

if [ -z "$GF_VERTICAL_PREVIEW_LOCATION" ]; then
  export GF_VERTICAL_PREVIEW_LOCATION="bottom"
fi

if [ -z "$GF_HORIZONTAL_PREVIEW_LOCATION" ]; then
  export GF_HORIZONTAL_PREVIEW_LOCATION="right"
fi

if [ -z "$GF_HORIZONTAL_PREVIEW_PERCENT_CALCULATION" ]; then
  export GF_HORIZONTAL_PREVIEW_PERCENT_CALCULATION='max(50, min(80, 100 - ((7000 + (11 * __WIDTH__))  / __WIDTH__)))'
fi

if [ -z "$GF_HORIZONTAL_SMALL_SCREEN_CALCULATION" ]; then
  export GF_HORIZONTAL_SMALL_SCREEN_CALCULATION='__HEIGHT__ <= 30'
fi

if [ -z "$GF_VERTICAL_PREVIEW_PERCENT_CALCULATION" ]; then
  export GF_VERTICAL_PREVIEW_PERCENT_CALCULATION='max(50, min(80, 100 - ((4000 + (5 * __HEIGHT__)) / __HEIGHT__)))'
fi

if [ -z "$GF_VERTICAL_SMALL_SCREEN_CALCULATION" ]; then
  export GF_VERTICAL_SMALL_SCREEN_CALCULATION='__HEIGHT__ <= 60'
fi

# -- Configuring External Command Style: --

# NB: used for highlighting search terms in diff output
if [ -n "$GF_GREP_COLOR" ]; then
  # NB: needs exporting as `grep` runs as a subprocess
  export GREP_COLOR="$GF_GREP_COLOR"
fi

if [ -n "$GF_BAT_STYLE" ]; then
  # NB: needs exporting as `bat` runs as a subprocess
  export BAT_STYLE="$GF_BAT_STYLE"
fi

if [ -n "$GF_BAT_THEME" ]; then
  # NB: needs exporting as `bat` runs as a subprocess
  export BAT_THEME="$GF_BAT_THEME"
fi

# -- Configuring `$EDITOR`: --

if [ -z "$GF_EDITOR_ARGS" ]; then
  export GF_EDITOR_ARGS=''
fi

# -- Configuring `git`: --

# `diff.external` is loaded once by the validated parent and exported to helpers.
# Keeping the git-config lookup out of this always-sourced file protects the
# helper hot path; core helpers lazily fall back to the same lookup when invoked
# directly without a parent.

if [ -z "$GF_DIFF_SEARCH_DEFAULTS" ]; then
  export GF_DIFF_SEARCH_DEFAULTS="-G"
fi

if [ -z "$GF_GH_PR_FORMAT" ]; then
  export GF_GH_PR_FORMAT='{{range .}}{{$icon := "·"}}{{$hasChecks := false}}{{$pending := false}}{{$failing := false}}{{range .statusCheckRollup}}{{$hasChecks = true}}{{if eq .__typename "CheckRun"}}{{if ne .status "COMPLETED"}}{{$pending = true}}{{else if or (eq .conclusion "FAILURE") (eq .conclusion "STARTUP_FAILURE") (eq .conclusion "TIMED_OUT") (eq .conclusion "ACTION_REQUIRED") (eq .conclusion "CANCELLED")}}{{$failing = true}}{{end}}{{else if eq .__typename "StatusContext"}}{{if eq .state "PENDING"}}{{$pending = true}}{{else if or (eq .state "FAILURE") (eq .state "ERROR")}}{{$failing = true}}{{end}}{{end}}{{end}}{{if $failing}}{{$icon = "❌"}}{{else if $pending}}{{$icon = "🔄"}}{{else if $hasChecks}}{{$icon = "✅"}}{{end}}{{tablerow $icon (printf "#%v" .number) .title (timeago .updatedAt)}}{{end}}'
fi

if [ -z "$GF_GH_ACTIONS_FORMAT" ]; then
  export GF_GH_ACTIONS_FORMAT='{{range .}}{{$icon := "⏳"}}{{if eq .status "in_progress"}}{{$icon = "🔄"}}{{else if eq .conclusion "success"}}{{$icon = "✅"}}{{else if eq .conclusion "failure"}}{{$icon = "❌"}}{{else if eq .conclusion "cancelled"}}{{$icon = "🚫"}}{{else if or (eq .conclusion "skipped") (eq .conclusion "neutral")}}{{$icon = "⏭"}}{{end}}{{tablerow $icon (timeago .updatedAt) .workflowName .headBranch .displayTitle (printf "%.0f" .databaseId)}}{{end}}'
fi

if [ -z "$GF_GH_ACTIONS_JOBS_FORMAT" ]; then
  export GF_GH_ACTIONS_JOBS_FORMAT='{{range .jobs}}{{$icon := "⏳"}}{{if eq .status "in_progress"}}{{$icon = "🔄"}}{{else if eq .conclusion "success"}}{{$icon = "✅"}}{{else if eq .conclusion "failure"}}{{$icon = "❌"}}{{else if eq .conclusion "cancelled"}}{{$icon = "🚫"}}{{else if or (eq .conclusion "skipped") (eq .conclusion "neutral")}}{{$icon = "⏭"}}{{end}}{{tablerow $icon (printf "%.0f" .databaseId) .name}}{{end}}'
fi

if [ -z "$GF_GH_ACTIONS_LIMIT" ]; then
  export GF_GH_ACTIONS_LIMIT="10"
fi
if [ -z "$GF_LOG_MENU_PARAMS" ]; then
  export GF_LOG_MENU_PARAMS='--pretty=oneline --abbrev-commit'
fi

if [ -z "$GF_REFLOG_MENU_PARAMS" ]; then
  export GF_REFLOG_MENU_PARAMS='--pretty=oneline --abbrev-commit'
fi

if [ -z "$GF_BASE_REMOTE" ]; then
  export GF_BASE_REMOTE=origin
fi

if [ -z "$GF_BASE_BRANCH" ]; then
  GF_BASE_BRANCH="$(git symbolic-ref -q "refs/remotes/${GF_BASE_REMOTE}/HEAD" || echo -n "main" | sed "s@^refs/remotes/${GF_BASE_REMOTE}/@@")"
  export GF_BASE_BRANCH
fi

if [ -r "./.git-fuzzy-config" ]; then
  # shellcheck disable=1091
  . "./.git-fuzzy-config"
fi

if [ -z "$GF_RELOAD_DEBOUNCE" ]; then
  export GF_RELOAD_DEBOUNCE="0.15"
fi
