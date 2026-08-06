#!/usr/bin/env bash

gf_helper_pr_menu_content() {
  gf_command_with_header 2 gh pr list --json number,title,labels,state,updatedAt,statusCheckRollup --template "$GF_GH_PR_FORMAT"
}

gf_helper_pr_number() {
  PR_NUMBER="${1#\#}"

  case "$PR_NUMBER" in
    ''|*[!0-9]*)
      return 1
      ;;
  esac

  printf '%s' "$PR_NUMBER"
}

gf_helper_pr_preview_content() {
  PR_NUMBER="$(gf_helper_pr_number "$1")" || return 0

  DIFF_PARAMS="$(gh pr view "$PR_NUMBER" --json baseRefName,headRefName --jq '"\(.baseRefName) \(.headRefName)"')"
  [ -z "$DIFF_PARAMS" ] && return

  BASE="${DIFF_PARAMS%% *}"
  HEAD="${DIFF_PARAMS##* }"

  gf_preview_shortcuts_header_with_inspect

  # shellcheck disable=2086
  gf_git_command_with_header 1 diff "$GF_BASE_REMOTE/$BASE" "$GF_BASE_REMOTE/$HEAD"
}

gf_helper_pr_inspect() {
  PR_NUMBER="$(gf_helper_pr_number "$1")" || return 0

  DIFF_PARAMS="$(gh pr view "$PR_NUMBER" --json baseRefName,headRefName --jq '"\(.baseRefName) \(.headRefName)"')"
  [ -z "$DIFF_PARAMS" ] && return

  BASE="${DIFF_PARAMS%% *}"
  HEAD="${DIFF_PARAMS##* }"

  trap 'exit 0' INT

  # shellcheck disable=2086
  gf_git_command_with_header 1 diff "$GF_BASE_REMOTE/$BASE" "$GF_BASE_REMOTE/$HEAD" |
    gf_helper_inspect_diff_renderer |
    gf_helper_inspect_pager
}

gf_helper_pr_select() {
  if [ -n "$1" ]; then
    # Fetch short branch names from the GitHub API as a space-separated string
    DIFF_PARAMS="$(gh pr view "$1" --json baseRefName,headRefName --jq '"\(.baseRefName) \(.headRefName)"')"
    if [ -n "$DIFF_PARAMS" ]; then
      # Split into separate vars; use remote tracking refs so locally-absent branches work
      BASE="${DIFF_PARAMS%% *}"
      HEAD="${DIFF_PARAMS##* }"
      gf_git_command_with_header 1 fuzzy diff "$GF_BASE_REMOTE/$BASE" "$GF_BASE_REMOTE/$HEAD"
    fi
  fi
}

gf_helper_pr_show() {
  if [ -n "$1" ]; then
    gh pr view "$1" --web
  fi
}

gf_helper_pr_log() {
  if [ -n "$1" ]; then
    # Fetch short branch names from the GitHub API as a space-separated string
    DIFF_PARAMS="$(gh pr view "$1" --json baseRefName,headRefName --jq '"\(.baseRefName) \(.headRefName)"')"
    if [ -n "$DIFF_PARAMS" ]; then
      # Split into separate vars; use remote tracking refs so locally-absent branches work
      BASE="${DIFF_PARAMS%% *}"
      HEAD="${DIFF_PARAMS##* }"
      # `..` syntax shows commits reachable from HEAD but not BASE
      gf_git_command_with_header 1 fuzzy log "$GF_BASE_REMOTE/$BASE..$GF_BASE_REMOTE/$HEAD"
    fi
  fi
}

gf_helper_pr_merge() {
  if [ -n "$1" ]; then
    gh pr merge "$1"
  fi
}
