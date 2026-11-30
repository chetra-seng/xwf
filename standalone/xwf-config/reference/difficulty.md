# Difficulty levels

| Level | Criteria | Model (`resolve.sh` key) |
|---|---|---|
| LOW | Mechanical, single file, no design choice: add a field, rename, text/doc change, simple mapping | `low_model` (default `haiku`) |
| MID | Multi-file feature following existing patterns: new endpoint/screen/command with its tests | `mid_model` (default `sonnet`) |
| HIGH | New design or cross-cutting: schema/data migration, auth/security, shared/core modules, external integrations, concurrency, performance | `high_model` (default `opus`) |

- When unsure, pick the higher level.

## Launching subagents
Tier model = the level's `*_model` value from `bash scripts/resolve.sh`. A short name such as `sonnet` means that model family's current model: where a launcher needs an exact `provider/model-id`, use the matching one. Pick launchers by the `launcher` value:

- `auto`: the first launcher below that works, in order.
- `omp`: launcher 1 only, so subagents show in omp's Agent Hub (Alt+A). Tier model rejected -> launch it again through the task tool without `model` (the session's model); record `omp-task/default`; tell the user once that tier models through the task tool need `task.perCallModel: on` and the models as `modelRoles` values in their global omp config (only the user changes it). Harness is not omp -> use `auto`.
- `headless`: launcher 2 only. `omp` not installed -> tell the user once, then use `auto` from launcher 3.

Launchers:

1. omp task tool (harness is omp; the brief's Working directory tells the subagent where to run): pass the tier's exact `provider/model-id` as the task `model`, or use a user-tagged `m<N>` agent (`^provider/model` in the user's message) as the task `agent`. Per-call `model` needs `task.perCallModel: on` and the model as a `modelRoles` value in the user's global omp config. Rejected -> go to 2 (`launcher=omp`: see above). Never edit omp config yourself.
2. omp CLI (any harness; `command -v omp` succeeds): run one headless omp process per task in the task's working directory (feature worktree, or task worktree under `--parallel`), each with its own session directory. `-p` reads the prompt from stdin.
   - Start: `sdir=$(mktemp -d)`; write the brief to `$sdir/brief.md`; run in the background `omp -p --model <tier> --cwd "<tree>" --session-dir "$sdir" < "$sdir/brief.md" > "$sdir/out.log" 2>&1`.
   - Finished when the process exits; its report is `$sdir/out.log`.
   - Send findings to the same subagent: write them to `$sdir/findings.md`; run `omp -p --continue --model <tier> --cwd "<tree>" --session-dir "$sdir" < "$sdir/findings.md" > "$sdir/out.log" 2>&1`.
   - Escalation: new `sdir` with the new tier. Delete each `sdir` once its task is `done` or `blocked`.
3. Claude Code subagent tool (omp not installed): set its `model` parameter to the tier model name. The brief's Working directory tells the subagent where to run.
4. None can select models: use the default model and note it in the task's PROGRESS.md Note.

Record the launcher and model in the task's PROGRESS.md Model column (e.g. `omp-cli/sonnet`, `omp-task/sonnet`).
