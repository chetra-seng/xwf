# xwf config

Usage: `xwf config [<key> <value> | <key> --unset] [--global]`. Goal: show and change xwf settings. Settings are git config keys; nothing else stores them.

| Key | Values | Default | Effect |
|---|---|---|---|
| `xwf.launcher` | `auto`, `omp`, `headless` | `auto` | Subagent launcher (`reference/difficulty.md`). `omp`: omp task tool only, subagents show in omp's Agent Hub (Alt+A). `headless`: `omp -p` processes only. `auto`: first launcher that works. |
| `xwf.lowModel` | model name or `provider/model-id` | `haiku` | Model for LOW tasks |
| `xwf.midModel` | same | `sonnet` | Model for MID tasks |
| `xwf.highModel` | same | `opus` | Model for HIGH tasks |
| `xwf.worktreeRoot` | directory | parent of the main checkout | Where feature worktrees are created; relative paths resolve from the main checkout |

Users may type a key without the `xwf.` prefix and in any case (`launcher`, `midmodel`); map it to the key above. Any other key -> refuse and list the keys.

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
4. Validate before writing:
   - `xwf.launcher`: exactly `auto`, `omp` or `headless`.
   - Models: one non-empty token without spaces. With `launcher=omp`, the omp task tool needs an exact `provider/model-id`; when `omp` is installed, `omp models <provider>` lists them. Suggest the exact id for a short name; keep what the user chooses.
   - `xwf.worktreeRoot`: warn if the directory does not exist; it is resolved per repo, so a relative path suits repo scope better than global.
5. Write: `git config [--global] <key> <value>`, or `git config [--global] --unset <key>`. Change only `xwf.*` keys. A repo-scope value hides a global one: when writing global and the repo also sets the key, say so and offer to unset the repo value.
6. `xwf.launcher` set to `omp` and `omp` installed -> run `omp config get task.perCallModel`. Not `on` -> tell the user: subagents will show in Alt+A but all run on the session's model; to keep a model per level, they add to their global omp config (`~/.omp/agent/config.yml`) `task.perCallModel: on` and each model as a `modelRoles` value (any role name, e.g. `xwf_mid: <provider/model-id>`). Never edit omp config yourself.
7. Inside a git repo, run `bash scripts/resolve.sh` and report the effective `launcher`, `low_model`, `mid_model`, `high_model`. On `error=invalid-launcher`, go back to step 3 for `xwf.launcher`.

Settings take effect at the next xwf command; nothing needs a restart.
