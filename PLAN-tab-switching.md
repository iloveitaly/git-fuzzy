# Plan: Tab-like Subcommand Switching via `become`

## Context
Switching between git-fuzzy subcommands (status, pr, actions) requires quitting and relaunching. Adding `become`-based keybindings lets users laterally switch between subcommands — like switching tabs.

## Keybindings
| Key | fzf syntax | Action |
|-----|-----------|--------|
| Alt-Shift-S | `alt-S` | `become(git fuzzy status)` |
| Alt-Shift-P | `alt-P` | `become(git fuzzy pr)` |
| Alt-Shift-A | `alt-A` | `become(git fuzzy actions)` |

No conflicts: existing alt bindings are all lowercase (`alt-o`, `alt-l`, `alt-m`, `alt-s`, etc.).

## Files to modify

### 1. `lib/core.sh` — Add global switching binds
Add `--bind` options to `GIT_FUZZY_FZF_DEFAULT_OPTS` (lines ~13-29). These apply to all fzf instances, so switching works from any view.

```sh
--bind 'alt-S:become(git fuzzy status)' \
--bind 'alt-P:become(git fuzzy pr)' \
--bind 'alt-A:become(git fuzzy actions)' \
```

### 2. `lib/core.sh` — Define a switch hint string
```sh
GF_SWITCH_HINT="Alt-Shift: S=status  P=pr  A=actions"
```

### 3. Module headers — Append switch hint
Each of the three target modules has its own header. Append `$GF_SWITCH_HINT` to each:

- **`lib/modules/status.sh`** (line 31): `--header` already references `$GF_STATUS_HEADER`. Update `GF_STATUS_HEADER` definition (in `lib/load-configs.sh` or status.sh) to include the hint.
- **`lib/modules/gh/pr.sh`** (line 30): `GF_PR_HEADER` defined at top of file — append hint.
- **`lib/modules/gh/actions.sh`** (lines 8, 14): `GF_ACTIONS_HEADER` and `GF_ACTIONS_JOBS_HEADER` — append hint.

The hint line goes on its own line within the header so it's visually distinct from subcommand-specific bindings.

## How `become` works
- `become` replaces the current fzf process entirely. Fresh list, fresh preview.
- If nested (e.g., PR→diff, then switch to actions), `become` replaces the innermost fzf. Escape returns to the parent (PR list). This is natural.
- `pr` and `actions` require `gh` — the entry point gates on this, so switching fails gracefully.

## Verification
1. `git fuzzy status` → Alt-Shift-P → PR list loads
2. PR list → Alt-Shift-A → actions runs load
3. Actions → Alt-Shift-S → status loads
4. Nested: PR → Enter (diff) → Alt-Shift-A → actions loads; Escape → back to PR list
5. Existing bindings: Alt-S (lowercase, stage in status), Alt-O/L/M (pr actions) still work

## Future extensibility
- More subcommands can be added to the switching ring (log, branch, diff, stash, reflog)
- Keys could be made configurable via env vars (e.g., `GIT_FUZZY_SWITCH_STATUS_KEY`)
