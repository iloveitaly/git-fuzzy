#!/usr/bin/env bash

GIT_FUZZY_PR_REFRESH_KEY="${GIT_FUZZY_PR_REFRESH_KEY:-ctrl-r}"

# shellcheck disable=2016
GF_PR_HEADER='
   '"${YELLOW}${BOLD}∆${NORMAL} ${GREEN}diff${NORMAL}  ${WHITE}Enter${NORMAL}"'
   '"${BOLD}🌐${NORMAL} ${GREEN}web${NORMAL}  ${WHITE}Alt-O${NORMAL}"'
   '"   ${GREEN}log${NORMAL}  ${WHITE}Alt-L${NORMAL}"'
   '"   ${GREEN}merge${NORMAL}  ${WHITE}Alt-M${NORMAL}"'
   '"   ${GREEN}refresh${NORMAL}  ${WHITE}${GIT_FUZZY_PR_REFRESH_KEY}${NORMAL}"'

'

gf_fzf_pr_select() {
  if [ "$(particularly_small_screen)" = '1' ]; then
    GF_PR_HEADER=''
  fi

  local port=$((RANDOM % 16384 + 32768))

  # Auto-refresh the PR list every 30s via fzf's HTTP listen API
  (
    while true; do
      sleep 30
      curl -s "localhost:$port" -d 'reload(git fuzzy helper pr_menu_content)' 2>/dev/null || break
    done
  ) &
  local refresh_pid=$!

  gf_fzf -m 2 \
    --listen "$port" \
    --header="$GF_PR_HEADER" \
    --header-lines 2 \
    --preview 'git fuzzy helper pr_preview_content {2}' \
    --bind 'alt-o:execute-silent(git fuzzy helper pr_show {2})' \
    --bind 'alt-l:execute(git fuzzy helper pr_log {2})' \
    --bind "$(gf_inspect_binding pr_inspect '{2}')" \
    --bind 'alt-m:execute(git fuzzy helper pr_merge {2})' \
    --bind 'enter:execute(git fuzzy helper pr_select {2})' \
    --bind "$(lowercase "$GIT_FUZZY_PR_REFRESH_KEY"):reload(git fuzzy helper pr_menu_content)"

  kill "$refresh_pid" 2>/dev/null
  wait "$refresh_pid" 2>/dev/null
}

gf_pr() {
  if [ "$GH_AVAILABLE" = 'YES' ]; then
    gf_command_logged git fetch "$GF_BASE_REMOTE"
    if [ $# -eq 0 ]; then
      git fuzzy helper pr_menu_content | gf_fzf_pr_select
    elif [[ "$1" =~ [0-9]+ ]]; then
      # Fetch short branch names from the GitHub API as a space-separated string
      DIFF_PARAMS="$(gh pr view "$1" --json baseRefName,headRefName --jq '"\(.baseRefName) \(.headRefName)"')"
      if [ -n "$DIFF_PARAMS" ]; then
        # Split into separate vars; use remote tracking refs so locally-absent branches work
        BASE="${DIFF_PARAMS%% *}"
        HEAD="${DIFF_PARAMS##* }"
        git fuzzy diff "$GF_BASE_REMOTE/$BASE" "$GF_BASE_REMOTE/$HEAD"
      fi
    else
      gf_log_error '`git fuzzy pr` only accepts one numeric parameter, the PR number'
    fi
  else
    gf_log_error '`gh` not available; this command requires `gh` to be installed'
    return 1
  fi
}
