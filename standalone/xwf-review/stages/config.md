# xwf config

Usage: `xwf config [<key> <value> | <key> --unset] [--user | --project | --local]`. Goal: show and change xwf settings.

Settings live in three JSON files (CORE.md). Read and write them only with `bash scripts/settings.sh`; never edit them by hand.

| Scope | File | Who it affects | Git |
|---|---|---|---|
| `user` | `~/.xwf/settings.json` | you, every repo | outside any repo |
| `project` | `<main_root>/.xwf/settings.json` | everyone in this repo | committed |
| `local` | `<main_root>/.xwf/settings.local.json` | you, this repo | hidden via `.git/info/exclude` |

Precedence: `local` > `project` > `user` > default.

| Key | Values | Default | Scopes | Effect |
|---|---|---|---|---|
| `launcher` | `auto`, `omp`, `headless` | `auto` | all | Subagent launcher (`reference/difficulty.md`). `auto`: native agents in Codex or omp, otherwise `omp -p` if installed, then the host's tool. `omp`: omp task tool inside omp. `headless`: prefer `omp -p`. |
| `choreModel` | model name or `provider/model-id`, optionally `:<effort>` (`minimal`, `low`, `medium`, `high`, `xhigh`, `max`) | `haiku` | all | Model and effort for CHORE tasks and for reading long test, build and install output; use the cheapest model. No effort suffix: the launcher's default effort |
| `lowModel` | same | `haiku` | all | Model and effort for LOW tasks |
| `midModel` | same | `sonnet` | all | Model and effort for MID tasks |
| `highModel` | same | `opus` | all | Model and effort for HIGH tasks |
| `tuios` | `auto`, `off` | `auto` | all | `auto`: `xwf run` starts each feature in its own tuios session when `tuios` is installed (`stages/run.md`, "Dispatch"). `off`: features run in the current session |
| `autoPr` | `true`, `false` | `false` | all | `true`: `xwf finish` pushes the feature branch and opens a pull request with `gh` instead of merging locally, without asking; `xwf run` continues into finish once every task is `done`. Needs the GitHub CLI (`gh`) |
| `baseBranch` | branch name | unset: the branch you are on | all | Branch new features start from and `xwf finish` merges back into. Existing features keep the base recorded when their branch was created |
| `branchPrefix` | prefix ending in `/` | `xwf/` | all | Prefix suggested for new feature branches (`<prefix><slug>`); `xwf feature` lets the user pick another per feature. Existing branches keep their names |
| `worktreeRoot` | directory | parent of the main checkout | `user`, `local` | Where feature worktrees are created; relative paths resolve from the main checkout. A path on each person's machine, so never in `project` |

Users may type a key in any case, with or without an `xwf.` prefix (`launcher`, `midmodel`, `xwf.baseBranch`); `settings.sh` maps it. Any other key -> refuse and list the keys.

## Steps

1. Scope:
   - `--user`, `--project` or `--local` -> that scope.
   - Else inside a git repo (`git rev-parse --show-toplevel` succeeds) -> ask, with the table above: user (default), project, or local. `worktreeRoot` -> offer only user and local.
   - Else -> user.
2. Show the current values: `bash scripts/settings.sh show` prints `<key> TAB <scope> TAB <value>` per key, with scope `local`, `project`, `user` or `default`. Report one table: key, value, where it comes from. Skip the `setupVersion` and `ignored` lines.
3. Pick changes:
   - `<key> <value>` given -> that change.
   - `<key> --unset` given -> remove it in the chosen scope.
   - No arguments -> ask which keys to change and their new values, offering the values in the table above (current value marked). Nothing to change -> stop.
   - Models: offer a pick list for the effective launcher, with the current value marked. Native Codex: use its model catalog if available, with tier suggestions from `reference/difficulty.md`. omp: group the chat models from `omp models` by provider, using exact `provider/model-id`. Otherwise offer `haiku`, `sonnet`, `opus`. In all cases accept model IDs the user types. Then offer an effort for that model: none (default; the launcher decides) or a level it supports; save `<model>:<effort>`. Ask per level (CHORE, LOW, MID, HIGH); a level left alone keeps its value.
4. Check before writing (`settings.sh` refuses invalid values itself):
   - Models: inside omp, xwf needs an exact `provider/model-id` for its project agents (`reference/difficulty.md`); suggest the exact id for a short name; keep what the user chooses.
   - `worktreeRoot`: warn if the directory does not exist.
   - `baseBranch`: inside a repo, warn if no local branch has that name. User scope: warn that every repo needs a branch with that name; project or local usually fits better.
   - `branchPrefix` other than `xwf/`: tell the risks from `reference/worktrees.md` ("Branch prefix") and write only on yes. Project scope sets it for the whole team; say so.
   - `tuios` `auto`: warn if `command -v tuios` fails; features then run in the current session.
   - `autoPr` `true`: `settings.sh` refuses it without `gh` on the PATH. Warn if `gh auth status` fails (`gh auth login`). Project scope turns it on for the whole team, and each member needs `gh`; say so.
5. Write: `bash scripts/settings.sh set <scope> <key> <value>`, or `bash scripts/settings.sh unset <scope> <key>`. An `error=` line -> report it and go back to step 3:
   - `error=invalid-key`, `error=invalid-launcher`, `error=invalid-model`, `error=invalid-tuios`, `error=invalid-auto-pr`, `error=invalid-base-branch`, `error=invalid-branch-prefix`, `error=invalid-value`: the value or key is not allowed; show the table.
   - `error=gh-missing`: `autoPr true` needs the GitHub CLI; tell the user to install `gh` (https://cli.github.com) and run `gh auth login`, then try again.
   - `error=key-not-allowed-in-scope`: `worktreeRoot` in project scope; offer user or local.
   - `error=not-a-git-repo`: project and local need a repo; offer user.
6. Higher scopes hide lower ones. When the key is also set in a higher-precedence scope (from step 2), say so and offer to unset it there.
7. Project scope: the file is meant to be committed. Tell the user its path (`bash scripts/settings.sh path project`) and offer to commit it alone (`chore: xwf project settings`, or the repo's convention). Never commit without a yes.
8. Inside a git repo, run `bash scripts/resolve.sh` and report the effective `launcher`, `chore_model`, `low_model`, `mid_model`, `high_model` (each with its `*_effort` when set), `tuios`, `auto_pr`, `base_branch` (empty: the branch you are on), and `branch_prefix`.

Settings take effect at the next xwf command; nothing needs a restart.
