# Difficulty levels

| Level | Criteria | Model (`resolve.sh` key) |
|---|---|---|
| LOW | Mechanical, single file, no design choice: add a field, rename, text/doc change, simple mapping | `low_model` (`haiku`) |
| MID | Multi-file feature following existing patterns: new endpoint/screen/command with its tests | `mid_model` (`sonnet`) |
| HIGH | New design or cross-cutting: schema/data migration, auth/security, shared/core modules, external integrations, concurrency, performance | `high_model` (`opus`) |

- When unsure, pick the higher level.

### Codex model defaults

For a default name, use the first listed model available for native subagents in this session, in order. This also applies to existing settings that still use these short names. If none is available, ask for a supported model ID for that tier; never substitute the parent model.

| Default name | Codex model IDs in preference order |
|---|---|
| `haiku` | `gpt-6-luna` |
| `sonnet` | `gpt-6.2-sol`, `gpt-6.1-sol`, `gpt-6-sol` |
| `opus` | `gpt-6.2-astra`, `gpt-6-astra` |

## Launching subagents
Tier model = the level's `*_model` value from `bash scripts/resolve.sh`, interpreted by the selected launcher. Pick by the `launcher` value:

- `auto`: omp task tool inside omp; native Codex agents inside Codex; otherwise omp CLI, then the host's subagent tool.
- `omp`: omp task tool only, so subagents show in omp's Agent Hub (Alt+A). Outside omp, use `auto`.
- `headless`: omp CLI only. If `omp` is not installed, tell the user once and use the host's subagent tool (native Codex or Claude Code).

Launchers:

1. omp task tool with xwf project agents (harness is omp). Needs no omp config: omp runs a project agent on the `model` in its frontmatter.
   - Agents: before the first launch in a run, and after any `*_model` change, run `bash scripts/omp-agents.sh <low> <mid> <high>` (exact `provider/model-id` per level; resolve short names via `omp models`) from the directory the omp session started in, not from the feature worktree unless the session started there. It writes `xwf-low`, `xwf-mid`, `xwf-high` to `<toplevel>/.omp/agents/` (omp loads them without a restart) and hides them from git through `info/exclude`. An `error=` line -> stop and report it.
   - Launch: task tool with `agent: xwf-<level>` (e.g. `xwf-mid`) and the brief as the task. Never pass `model`. The brief's Working directory tells the subagent where to run.
   - Findings to the same subagent: message it (`agent://<id>`); if it is gone, launch a new one with the brief plus the findings.
   - Agent not found or the launch fails -> `auto`: go to the omp CLI. `omp`: launch the task tool's default agent instead (session model), record `omp-task/default`, tell the user once.
2. Codex native subagents (harness is Codex):
   - Use `spawn_agent` with the brief as `message` and the tier model as `model`. Resolve `haiku`/`sonnet`/`opus` from the table above; otherwise use the configured model ID (strip an `openai/` or `openai-codex/` prefix). Do not omit `model`.
   - Use `fork_turns: "none"` when supported (older clients: `fork_context: false`). A full-history fork cannot override the parent model. If `task_name` is supported, use a unique lowercase name such as `xwf_<task_id>_<launch_number>`. Keep the returned ID or task path. Use the brief's absolute Working directory for shell commands and absolute paths within it for file tools. The agent inherits the parent's sandbox.
   - Wait for completion before review. Send review findings to the same agent using `followup_task` (older clients: `send_input`), then wait again. If it is gone, start a new agent at the same level with the brief and findings. Close any agent the client keeps open once it is no longer needed; escalation starts a fresh agent on the next tier.
   - Missing model override support, an unavailable model, or a rejected launch -> follow the launch-error path in `stages/run.md` step 4, not the failed-review path. Tell the user to enable or update Codex subagents or choose a supported ID via `xwf config <level>Model <id>`, as applicable. Do not silently switch models or providers.
3. omp CLI (`command -v omp` succeeds and selected above): run one headless omp process per task in its working directory, each with its own session directory. Resolve short names to exact `provider/model-id` values via `omp models`. `-p` reads the prompt from stdin.
   - Start: `sdir=$(mktemp -d)`; write the brief to `$sdir/brief.md`; run in the background `omp -p --model <tier> --cwd "<tree>" --session-dir "$sdir" < "$sdir/brief.md" > "$sdir/out.log" 2>&1`.
   - Finished when the process exits; its report is `$sdir/out.log`.
   - Send findings to the same subagent: write them to `$sdir/findings.md`; run `omp -p --continue --model <tier> --cwd "<tree>" --session-dir "$sdir" < "$sdir/findings.md" > "$sdir/out.log" 2>&1`.
   - Escalation: new `sdir` with the new tier. Delete each `sdir` once its task is `done` or `blocked`.
4. Claude Code subagent tool (selected above): set its `model` parameter to the tier model's short name (`haiku`, `sonnet` or `opus`). A full id maps to the family it names (e.g. `anthropic/claude-sonnet-5-5` -> `sonnet`). A non-Claude id -> use the default model and note it in the task's PROGRESS.md Note. The brief's Working directory tells the subagent where to run.
5. Other harnesses: if the host has a subagent tool but cannot select models, use its default model and note it in the task's PROGRESS.md Note. If it has no subagent tool, report that `xwf run` needs a launcher.

Record the launcher and actual model in the task's PROGRESS.md Model column (e.g. `codex-agent/gpt-6-luna`, `omp-task/sonnet`, `omp-cli/sonnet`).
