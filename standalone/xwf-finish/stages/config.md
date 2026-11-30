# xwf config

Usage: `xwf config [<key> <value> | <key> --unset] [--global]`. Goal: show and change xwf settings. Settings are git config keys; nothing else stores them.

| Key | Values | Default | Effect |
|---|---|---|---|
| `xwf.launcher` | `auto`, `omp`, `headless` | `auto` | Subagent launcher (`reference/difficulty.md`). `omp`: omp task tool only, subagents show in omp's Agent Hub (Alt+A). `headless`: `omp -p` processes only. `auto`: first launcher that works. |
| `xwf.lowModel` | model name or `provider/model-id` | `haiku` | Model for LOW tasks |
| `xwf.midModel` | same | `sonnet` | Model for MID tasks |
| `xwf.highModel` | same | `opus` | Model for HIGH tasks |
| `xwf.worktreeRoot` | directory | parent of the main checkout | Where feature worktrees are created; relative paths resolve from the main checkout |
| `xwf.baseBranch` | branch name | unset: the branch you are on | Branch new features start from and `xwf finish` merges back into. Existing features keep the base in their branch name (`xwf/<base>/<slug>`) |

Users may type a key without the `xwf.` prefix and in any case (`launcher`, `midmodel`, `basebranch`); map it to the key above. Any other key -> refuse and list the keys.

## Steps

1. Scope:
   - `--global` -> global (`git config --global`, every repo).
   - Else inside a git repo (`git rev-parse --show-toplevel` succeeds) -> ask: this repo (`git config`, shared by all its worktrees; wins over global) or global. Default: global.
   - Else -> global.
2. Show the current values: for each key, `git config --show-scope --get <key>` (inside a repo; outside, `git config --global --get <key>`). Report one table: key, value (or `default: <default>`), scope (`global`, `local`, ...).
3. Pick changes:
   - `<key> <value>` given -> that change.
   - `<key> --unset` given -> remove it in the chosen scope.
   - No arguments -> ask which keys to change and their new values, offering the values in the table above (current value marked). Nothing to change -> stop.
   - Models: offer a pick list, not only the defaults. `omp` installed -> the chat models from `omp models` (exact `provider/model-id`), grouped by provider, current value marked. Otherwise -> `haiku`, `sonnet`, `opus`, or any model id the user types. Ask per level (LOW, MID, HIGH); a level left alone keeps its value.
4. Validate before writing:
   - `xwf.launcher`: exactly `auto`, `omp` or `headless`.
   - Models: one non-empty token without spaces. Inside omp, xwf needs an exact `provider/model-id` for its project agents (`reference/difficulty.md`); suggest the exact id for a short name; keep what the user chooses.
   - `xwf.worktreeRoot`: warn if the directory does not exist; it is resolved per repo, so a relative path suits repo scope better than global.
   - `xwf.baseBranch`: `git check-ref-format --branch <value>` must succeed, and the name must not start with `xwf/` or `xwf-task/`. Inside a repo, warn if no local branch has that name. Global scope: warn that every repo needs a branch with that name; repo scope usually fits better.
5. Write: `git config [--global] <key> <value>`, or `git config [--global] --unset <key>`. Change only `xwf.*` keys. A repo-scope value hides a global one: when writing global and the repo also sets the key, say so and offer to unset the repo value.
6. Inside a git repo, run `bash scripts/resolve.sh` and report the effective `launcher`, `low_model`, `mid_model`, `high_model`, and `base_branch` (empty: the branch you are on). On `error=invalid-launcher`, go back to step 3 for `xwf.launcher`.

Settings take effect at the next xwf command; nothing needs a restart.
