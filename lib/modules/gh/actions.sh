#!/usr/bin/env bash

GIT_FUZZY_ACTIONS_LOG_KEY="${GIT_FUZZY_ACTIONS_LOG_KEY:-Alt-L}"
GIT_FUZZY_ACTIONS_WATCH_KEY="${GIT_FUZZY_ACTIONS_WATCH_KEY:-Alt-W}"
GIT_FUZZY_ACTIONS_OPEN_KEY="${GIT_FUZZY_ACTIONS_OPEN_KEY:-Alt-O}"
GIT_FUZZY_ACTIONS_REFRESH_KEY="${GIT_FUZZY_ACTIONS_REFRESH_KEY:-ctrl-r}"

# shellcheck disable=2016
GF_ACTIONS_HEADER='   '"${GREEN}jobs${NORMAL}  ${WHITE}Enter / ${GIT_FUZZY_ACTIONS_LOG_KEY}${NORMAL}"'
   '"${BOLD}🌐${NORMAL} ${GREEN}web${NORMAL}   ${WHITE}${GIT_FUZZY_ACTIONS_OPEN_KEY}${NORMAL}"'
   '"   ${GREEN}watch${NORMAL} ${WHITE}${GIT_FUZZY_ACTIONS_WATCH_KEY}${NORMAL}"'
   '"   ${GREEN}refresh${NORMAL} ${WHITE}${GIT_FUZZY_ACTIONS_REFRESH_KEY}${NORMAL}"'

'

GF_ACTIONS_JOBS_HEADER='   '"${GREEN}logs${NORMAL}  ${WHITE}Enter${NORMAL}"'
   '"${BOLD}🌐${NORMAL} ${GREEN}web${NORMAL}   ${WHITE}${GIT_FUZZY_ACTIONS_OPEN_KEY}${NORMAL}"'
   '"   ${GREEN}refresh${NORMAL} ${WHITE}${GIT_FUZZY_ACTIONS_REFRESH_KEY}${NORMAL}"'

'

gf_fzf_actions() {
  if [ "$(particularly_small_screen)" = '1' ]; then
    GF_ACTIONS_HEADER=''
  fi

  gf_fzf_one \
    --query "$(git branch --show-current)" \
    --no-hscroll \
    --header='   Loading...' \
    --header-lines=2 \
    --preview 'git fuzzy helper actions_preview_content {-1}' \
    --bind 'click-header:reload(git fuzzy helper actions_menu_content)' \
    --bind 'backward-eof:reload(git fuzzy helper actions_menu_content)' \
    --bind "load:change-header($GF_ACTIONS_HEADER)" \
    --bind "$(lowercase "$GIT_FUZZY_ACTIONS_LOG_KEY"):execute(git fuzzy helper actions_log {-1})" \
    --bind "$(lowercase "$GIT_FUZZY_ACTIONS_WATCH_KEY"):execute(git fuzzy helper actions_watch {-1})" \
    --bind "$(lowercase "$GIT_FUZZY_ACTIONS_OPEN_KEY"):execute-silent(git fuzzy helper actions_web {-1})" \
    --bind "$(lowercase "$GIT_FUZZY_ACTIONS_REFRESH_KEY"):reload(git fuzzy helper actions_menu_content)" \
    --bind 'enter:execute(git fuzzy actions {-1})' \
    --bind 'start:change-preview-window(follow)'  # fires once at fzf startup; appends 'follow' to existing preview-window settings so preview auto-scrolls to bottom
}

gf_fzf_actions_jobs() {
  local run_id="$1"
  local run_id_quoted
  run_id_quoted="$(quote_params "$run_id")"

  if [ "$(particularly_small_screen)" = '1' ]; then
    GF_ACTIONS_JOBS_HEADER=''
  fi

  gf_fzf_one \
    --header="$GF_ACTIONS_JOBS_HEADER" \
    --header-lines=2 \
    --preview 'git fuzzy helper actions_jobs_preview_content {2}' \
    --bind "click-header:reload(git fuzzy helper actions_jobs_menu_content $run_id_quoted)" \
    --bind "backward-eof:reload(git fuzzy helper actions_jobs_menu_content $run_id_quoted)" \
    --bind "load:change-header($GF_ACTIONS_JOBS_HEADER)" \
    --bind "$(lowercase "$GIT_FUZZY_ACTIONS_OPEN_KEY"):execute-silent(git fuzzy helper actions_job_web {2})" \
    --bind "$(lowercase "$GIT_FUZZY_ACTIONS_REFRESH_KEY"):reload(git fuzzy helper actions_jobs_menu_content $run_id_quoted)" \
    --bind 'enter:execute(if [ "{1}" = "🔄" ]; then git fuzzy helper actions_job_log_follow {2}; else git fuzzy helper actions_job_log {2}; fi)' \
    --bind 'start:change-preview-window(follow)'  # fires once at fzf startup; appends 'follow' to existing preview-window settings so preview auto-scrolls to bottom
}

gf_actions() {
  if [ "$GH_AVAILABLE" = 'YES' ]; then
    if [ -n "$1" ]; then
      git fuzzy helper actions_jobs_menu_content "$1" | gf_fzf_actions_jobs "$1"
    else
      git fuzzy helper actions_menu_content | gf_fzf_actions
    fi
  else
    gf_log_error '`gh` not available; this command requires `gh` to be installed'
    return 1
  fi
}
