# Difficulty levels

| Level | Criteria | Model (`resolve.sh` key) |
|---|---|---|
| LOW | Mechanical, single file, no design choice: add a field, rename, text/doc change, simple mapping | `low_model` (default `haiku`) |
| MID | Multi-file feature following existing patterns: new endpoint/screen/command with its tests | `mid_model` (default `sonnet`) |
| HIGH | New design or cross-cutting: schema/data migration, auth/security, shared/core modules, external integrations, concurrency, performance | `high_model` (default `opus`) |

- When unsure, pick the higher level.

## Launching subagents
Tier model = the level's `*_model` value from `bash scripts/resolve.sh`. A short name such as `sonnet` means that model family's current model: where a launcher needs an exact `provider/model-id`, use the matching one (omp: `omp models <provider>` lists them). Pick launchers by the `launcher` value:

- `auto`: the first launcher below that works, in order.
- `omp`: launcher 1 only, so subagents show in omp's Agent Hub (Alt+A). Harness is not omp -> use `auto`.
- `headless`: launcher 2 only. `omp` not installed -> tell the user once, then use `auto` from launcher 3.

Launchers:

1. omp task tool with xwf project agents (harness is omp). Needs no omp config: omp runs a project agent on the `model` in its frontmatter.
   - Agents: before the first launch in a run, and after any `*_model` change, run `bash scripts/omp-agents.sh <low> <mid> <high>` (exact `provider/model-id` per level) from the directory the omp session started in, not from the feature worktree unless the session started there. It writes `xwf-low`, `xwf-mid`, `xwf-high` to `<toplevel>/.omp/agents/` (omp loads them without a restart) and hides them from git through `info/exclude`. An `error=` line -> stop and report it.
   - Launch: task tool with `agent: xwf-<level>` (e.g. `xwf-mid`) and the brief as the task. Never pass `model`. The brief's Working directory tells the subagent where to run.
   - Findings to the same subagent: message it (`agent://<id>`); if it is gone, launch a new one with the brief plus the findings.
   - Agent not found or the launch fails -> `auto`: go to 2. `omp`: launch the task tool's default agent instead (session model), record `omp-task/default`, tell the user once.
2. omp CLI (any harness; `command -v omp` succeeds): run one headless omp process per task in the task's working directory (feature worktree, or task worktree under `--parallel`), each with its own session directory. `-p` reads the prompt from stdin.
   - Start: `sdir=$(mktemp -d)`; write the brief to `$sdir/brief.md`; run in the background `omp -p --model <tier> --cwd "<tree>" --session-dir "$sdir" < "$sdir/brief.md" > "$sdir/out.log" 2>&1`.
   - Finished when the process exits; its report is `$sdir/out.log`.
   - Send findings to the same subagent: write them to `$sdir/findings.md`; run `omp -p --continue --model <tier> --cwd "<tree>" --session-dir "$sdir" < "$sdir/findings.md" > "$sdir/out.log" 2>&1`.
   - Escalation: new `sdir` with the new tier. Delete each `sdir` once its task is `done` or `blocked`.
3. Claude Code subagent tool (omp not installed): set its `model` parameter to the tier model's short name (`haiku`, `sonnet` or `opus`). A full id maps to the family it names (e.g. `anthropic/claude-sonnet-5-5` -> `sonnet`). A non-Claude id -> use the default model and note it as in 4. The brief's Working directory tells the subagent where to run.
4. None can select models: use the default model and note it in the task's PROGRESS.md Note.

Record the launcher and model in the task's PROGRESS.md Model column (e.g. `omp-task/sonnet`, `omp-cli/sonnet`).
