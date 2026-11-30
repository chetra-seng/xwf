# xwf setup

Usage: `xwf setup [--global | --repo]`. Goal: first-run setup. Ask for each xwf setting one at a time, suggest a value, save the answers, and mark setup done. Every other xwf command except `xwf config` refuses to run until setup is done. Safe to re-run: it suggests the current values.

Settings are git config keys (the table in `stages/config.md`). Setup writes `xwf.launcher`, `xwf.lowModel`, `xwf.midModel`, `xwf.highModel`, optionally `xwf.worktreeRoot` and `xwf.baseBranch`, and the marker `xwf.setupVersion` = `1`, all in one scope.

## Steps

1. Scope:
   - `--global` -> global (`git config --global`): every repo, recommended.
   - `--repo` -> this repo (`git config`), shared by all its worktrees; refuse outside a git repo.
   - Neither, inside a git repo (`git rev-parse --show-toplevel` succeeds) -> ask: global (suggested) or this repo.
   - Neither, outside a git repo -> global.
2. Read the current values: `git config [--global] --get <key>` in the chosen scope. Suggested value per step = the current value if set, else the default below.
3. Ask one question per step, in this order. Show the suggested value as the preselected answer so the user can accept it as is.
   1. Launcher (`xwf.launcher`, default `auto`). Explain each option in one line:
      - `auto`: inside omp, omp's task tool (subagents show in the Agent Hub, Alt+A); elsewhere `omp -p` processes when omp is installed, else Claude Code's subagent tool.
      - `omp`: inside omp, always omp's task tool.
      - `headless`: always `omp -p` background processes (no Agent Hub entry; output in a log file).
   2. LOW model (`xwf.lowModel`, default `haiku`): mechanical single-file tasks.
   3. MID model (`xwf.midModel`, default `sonnet`): multi-file tasks following existing patterns.
   4. HIGH model (`xwf.highModel`, default `opus`): new design, cross-cutting or risky tasks.
      For steps 2-4: `omp` installed -> suggest the newest matching model from `omp models` as an exact `provider/model-id` (e.g. `haiku` -> the newest `anthropic/claude-haiku-*`) and offer the other chat models it lists; otherwise suggest the short name. Any model id the user types is fine.
   5. Worktree location (`xwf.worktreeRoot`, default: next to the main checkout, `<parent of main checkout>/<repo>-xwf-<slug>`). Offer the default or a directory; a relative path resolves from each repo's main checkout.
   6. Base branch (`xwf.baseBranch`, default: the branch you are on). Features start from it and `xwf finish` merges them back into it. Offer the default (recommended) or a branch name such as `main`; validate a name as in `stages/config.md`. Global scope with a branch name: warn that every repo needs that branch.
4. Show a summary table (setting, value, scope) and ask to save. No -> go back to the step the user wants to change.
5. Save, in the chosen scope:
   - `git config [--global] <key> <value>` for the launcher and the three models.
   - Worktree location and base branch: default -> `git config [--global] --unset <key>` if it is set in that scope; else set it.
   - Last: `git config [--global] xwf.setupVersion 1`.
   Change only `xwf.*` keys. Never edit omp or harness config.
6. Inside a git repo: run `bash scripts/resolve.sh`. Expect `setup=yes` and the saved values. A key the repo sets itself hides a global one: name it and offer `git config --unset <key>`. `setup=no` after a global save means the repo sets `xwf.setupVersion` to `0`; offer to unset it.
7. Report the saved values and how to change them later: `xwf config` for one setting, `xwf setup` to go through all of them again.

Next: re-run the command that sent the user here, or `xwf feature <request>` to start a feature.
