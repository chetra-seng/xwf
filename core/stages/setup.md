# xwf setup

Usage: `xwf setup`. Goal: first-run setup. Ask for each xwf setting one at a time, suggest a value, save the answers to your user settings, and mark setup done. Every other xwf command except `xwf config` refuses to run until setup is done. Safe to re-run: it suggests the current values.

Setup writes only the user file `~/.xwf/settings.json` (the scopes and keys are in `stages/config.md`): `launcher`, `choreModel`, `lowModel`, `midModel`, `highModel`, optionally `worktreeRoot`, `baseBranch`, `branchPrefix`, `tuios` and `autoPr`, and the marker `setupVersion` = `1`. Team and per-repo values belong in project or local scope through `xwf config`.

## Steps

1. Read the current values: `bash scripts/settings.sh show`. Suggested value per step = the value from the `user` scope if set, else the default below.
2. Ask one question per step, in this order. Show the suggested value as the preselected answer so the user can accept it as is.
   1. Launcher (`launcher`, default `auto`). Explain each option in one line:
      - `auto`: use native subagents inside Codex or omp; otherwise `omp -p` if installed, then the host's subagent tool.
      - `omp`: inside omp, always omp's task tool.
      - `headless`: `omp -p` background processes when omp is installed (no Agent Hub entry; output in a log file), otherwise the host's subagent tool.
   2. CHORE model (`choreModel`): mundane tasks (typos, version bumps, formatting, regenerated files) and reading long test, build and install output. Suggest the cheapest model available.
   3. LOW model (`lowModel`): mechanical single-file tasks.
   4. MID model (`midModel`): multi-file tasks following existing patterns.
   5. HIGH model (`highModel`): new design, cross-cutting or risky tasks.
      For steps 2-5, preselect the existing user value if set; otherwise preselect the portable alias (`haiku`, `haiku`, `sonnet`, `opus` respectively). Keep that alias as the choice's value. For native Codex, show the first available model from `reference/difficulty.md` beside it (e.g. `haiku — currently gpt-6-luna`); for omp, show the matching ID from `omp models`. If no matching model is available, say so and ask for a supported ID.
      Offer exact IDs from the chosen launcher's catalog as separate choices, including the ID shown beside the alias. Selecting or typing an exact ID pins it; accepting an alias never pins its displayed ID. Keep an existing pin unchanged unless the user chooses another value.
      Then ask that level's effort: none (preselected unless the existing value has a `:<effort>` suffix; the launcher's default applies) or a level the model supports (`minimal`, `low`, `medium`, `high`, `xhigh`, `max`). Save it as a suffix on the model: `opus:high`.
   6. Worktree location (`worktreeRoot`, default: next to the main checkout, `<parent of main checkout>/<repo>-xwf-<slug>`). Offer the default or a directory; a relative path resolves from each repo's main checkout.
   7. Base branch (`baseBranch`, default: the branch you are on). Features start from it and `xwf finish` merges them back into it. Offer the default (recommended) or a branch name such as `main`. A branch name here applies to every repo, so every repo needs that branch; per-repo choices fit `xwf config baseBranch <branch> --project` or `--local` better.
   8. Branch prefix (`branchPrefix`, default `xwf/`). New feature branches are named `<prefix><slug>`, and `xwf feature` still lets you pick another prefix per feature. Offer the default (recommended) or a prefix ending in `/`, such as `feat/`. A prefix other than `xwf/` -> tell the risks from `reference/worktrees.md` ("Branch prefix") before moving on.
   9. tuios sessions (`tuios`, default `auto`). `auto`: `xwf run` starts each feature in its own tuios session, in its worktree; `off`: features run in the current session. `command -v tuios` fails -> say tuios is not installed, so `auto` runs features in the current session until it is.
   10. Auto PR (`autoPr`, default `false`). `true`: `xwf finish` pushes the feature branch and opens a pull request with `gh` instead of merging locally, without asking, and `xwf run` continues into finish once every task is done. `command -v gh` fails -> say auto PR needs the GitHub CLI (https://cli.github.com), keep `false`, and move on without asking. `gh auth status` fails -> mention `gh auth login`.
3. Show a summary table (setting, value) and ask to save. No -> go back to the step the user wants to change.
4. Save with `bash scripts/settings.sh`:
   - `set user <key> <value>` for the launcher and the four models. For models, save the selected alias or explicit ID exactly as shown in the summary, not the alias's current resolution.
   - Worktree location, base branch, branch prefix, tuios sessions and auto PR: default -> `unset user <key>`; else `set user <key> <value>`.
   - Last: `set user setupVersion 1`.
   An `error=` line -> report it and ask that step again. Never edit omp or harness config.
5. Inside a git repo: run `bash scripts/resolve.sh`. Expect `setup=yes`. Keys the project or local file sets win over the user file: run `bash scripts/settings.sh show`, name each key whose scope is `project` or `local`, and say which value applies in this repo.
6. Report the saved values and how to change them later: `xwf config` for one setting or another scope, `xwf setup` to go through all of them again.

Next: re-run the command that sent the user here, or `xwf feature <request>` to start a feature.
