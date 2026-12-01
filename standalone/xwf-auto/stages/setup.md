# xwf setup

Usage: `xwf setup`. Goal: first-run setup. Ask for each xwf setting one at a time, suggest a value, save the answers to your user settings, and mark setup done. Every other xwf command except `xwf config` refuses to run until setup is done. Safe to re-run: it suggests the current values.

Setup writes only the user file `~/.xwf/settings.json` (the scopes and keys are in `stages/config.md`): `launcher`, `lowModel`, `midModel`, `highModel`, optionally `worktreeRoot`, `baseBranch` and `branchPrefix`, and the marker `setupVersion` = `1`. Team and per-repo values belong in project or local scope through `xwf config`.

## Steps

1. Read the current values: `bash scripts/settings.sh show`. Suggested value per step = the value from the `user` scope if set, else the default below.
2. Ask one question per step, in this order. Show the suggested value as the preselected answer so the user can accept it as is.
   1. Launcher (`launcher`, default `auto`). Explain each option in one line:
      - `auto`: use native subagents inside Codex or omp; otherwise `omp -p` if installed, then the host's subagent tool.
      - `omp`: inside omp, always omp's task tool.
      - `headless`: `omp -p` background processes when omp is installed (no Agent Hub entry; output in a log file), otherwise the host's subagent tool.
   2. LOW model (`lowModel`): mechanical single-file tasks.
   3. MID model (`midModel`): multi-file tasks following existing patterns.
   4. HIGH model (`highModel`): new design, cross-cutting or risky tasks.
      For steps 2-4, follow the chosen launcher (`reference/difficulty.md`):
      - Native Codex: suggest the first available model for that tier from the defaults table, or the existing user value if set (resolve any default alias using the table). Offer other models from the session's catalog when available; if a tier has no available suggestion, ask for a supported ID.
      - omp: suggest the newest matching model from `omp models` as an exact `provider/model-id` and offer the other chat models it lists.
      - Otherwise: suggest `haiku`, `sonnet`, `opus` respectively.
      An explicit user setting takes precedence over the default suggestion. Accept a model ID the user types.
   5. Worktree location (`worktreeRoot`, default: next to the main checkout, `<parent of main checkout>/<repo>-xwf-<slug>`). Offer the default or a directory; a relative path resolves from each repo's main checkout.
   6. Base branch (`baseBranch`, default: the branch you are on). Features start from it and `xwf finish` merges them back into it. Offer the default (recommended) or a branch name such as `main`. A branch name here applies to every repo, so every repo needs that branch; per-repo choices fit `xwf config baseBranch <branch> --project` or `--local` better.
   7. Branch prefix (`branchPrefix`, default `xwf/`). New feature branches are named `<prefix><slug>`, and `xwf feature` still lets you pick another prefix per feature. Offer the default (recommended) or a prefix ending in `/`, such as `feat/`. A prefix other than `xwf/` -> tell the risks from `reference/worktrees.md` ("Branch prefix") before moving on.
3. Show a summary table (setting, value) and ask to save. No -> go back to the step the user wants to change.
4. Save with `bash scripts/settings.sh`:
   - `set user <key> <value>` for the launcher and the three models.
   - Worktree location, base branch and branch prefix: default -> `unset user <key>`; else `set user <key> <value>`.
   - Last: `set user setupVersion 1`.
   An `error=` line -> report it and ask that step again. Never edit omp or harness config.
5. Inside a git repo: run `bash scripts/resolve.sh`. Expect `setup=yes`. Keys the project or local file sets win over the user file: run `bash scripts/settings.sh show`, name each key whose scope is `project` or `local`, and say which value applies in this repo.
6. Report the saved values and how to change them later: `xwf config` for one setting or another scope, `xwf setup` to go through all of them again.

Next: re-run the command that sent the user here, or `xwf feature <request>` to start a feature.
