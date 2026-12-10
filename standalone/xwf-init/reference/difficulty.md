# Difficulty levels

| Level | Criteria | Model (`resolve.sh` key) |
|---|---|---|
| CHORE | Mundane, no design or code logic: typo, comment or doc wording, a config value or version bump, a dependency bump through the package manager, formatter or lint autofix, regenerating generated files, moving files | `chore_model` (`haiku`) |
| LOW | Mechanical, single file, no design choice: add a field, rename, simple mapping | `low_model` (`haiku`) |
| MID | Multi-file feature following existing patterns: new endpoint/screen/command with its tests | `mid_model` (`sonnet`) |
| HIGH | New design or cross-cutting: schema/data migration, auth/security, shared/core modules, external integrations, concurrency, performance | `high_model` (`opus`) |

- When unsure, pick the higher level.
- CHORE subagents also read long command output for the orchestrator ("Output checks" below).

### Codex model defaults

For a default name, use the first listed model available for native subagents in this session, in order. This also applies to existing settings that still use these short names. If none is available, ask for a supported model ID for that tier; never substitute the parent model.

| Default name | Codex model IDs in preference order |
|---|---|
| `haiku` | `gpt-6-luna` |
| `sonnet` | `gpt-6.2-sol`, `gpt-6.1-sol`, `gpt-6-sol` |
| `opus` | `gpt-6.2-astra`, `gpt-6-astra` |

## Launching subagents
Tier model = the level's `*_model` value from `bash scripts/resolve.sh`, interpreted by the selected launcher. Tier effort = the level's `*_effort` value: the thinking/reasoning effort set by a `:<effort>` suffix on the model setting (`opus:high`; levels `minimal`, `low`, `medium`, `high`, `xhigh`, `max`). Empty -> pass no effort, so the launcher's own default applies; never copy the parent session's effort. Pick by the `launcher` value:

- `auto`: omp task tool inside omp; native Codex agents inside Codex; otherwise omp CLI, then the host's subagent tool.
- `omp`: omp task tool only, so subagents show in omp's Agent Hub (Alt+A). Outside omp, use `auto`.
- `headless`: omp CLI only. If `omp` is not installed, tell the user once and use the host's subagent tool (native Codex or Claude Code).

Launchers:

1. omp task tool with xwf project agents (harness is omp). Needs no omp config: omp runs a project agent on the `model` in its frontmatter.
   - Agents: before the first launch in a run, and after any `*_model` or `*_effort` change, run `bash scripts/omp-agents.sh <chore> <low> <mid> <high>` (exact `provider/model-id` per level, resolving short names via `omp models`, plus `:<effort>` when the level's effort is set, e.g. `anthropic/claude-opus-5-5:high`) from the directory the omp session started in, not from the feature worktree unless the session started there. It writes `xwf-chore`, `xwf-low`, `xwf-mid`, `xwf-high` to `<toplevel>/.omp/agents/` with the effort as `thinking-level` (omp loads them without a restart) and hides them from git through `info/exclude`. An `error=` line -> stop and report it.
   - Launch: task tool with `agent: xwf-<level>` (e.g. `xwf-mid`) and the brief as the task. Never pass `model` or `effort`. The brief's Working directory tells the subagent where to run.
   - Findings to the same subagent: message it (`agent://<id>`); if it is gone, launch a new one with the brief plus the findings.
   - Agent not found or the launch fails -> `auto`: go to the omp CLI. `omp`: launch the task tool's default agent instead (session model), record `omp-task/default`, tell the user once.
2. Codex native subagents (harness is Codex):
   - Use `spawn_agent` with the brief as `message` and the tier model as `model`. Resolve `haiku`/`sonnet`/`opus` from the table above; otherwise use the configured model ID (strip an `openai/` or `openai-codex/` prefix). Do not omit `model`. Tier effort set -> pass it as `reasoning_effort`; empty -> omit it (the model's default effort).
   - Use `fork_turns: "none"` when supported (older clients: `fork_context: false`). A full-history fork cannot override the parent model. If `task_name` is supported, use a unique lowercase name such as `xwf_<task_id>_<launch_number>`. Keep the returned ID or task path. Use the brief's absolute Working directory for shell commands and absolute paths within it for file tools. The agent inherits the parent's sandbox.
   - Wait for completion before review. Send review findings to the same agent using `followup_task` (older clients: `send_input`), then wait again. If it is gone, start a new agent at the same level with the brief and findings. Close any agent the client keeps open once it is no longer needed; escalation starts a fresh agent on the next tier.
   - Missing model or effort override support, an unavailable model, an effort the model rejects, or a rejected launch -> follow the launch-error path in `stages/run.md` step 4, not the failed-review path. Tell the user to enable or update Codex subagents or choose a supported value via `xwf config <level>Model <id>[:<effort>]`, as applicable. Do not silently switch models, efforts or providers.
3. omp CLI (`command -v omp` succeeds and selected above): run one headless omp process per task in its working directory, each with its own session directory. Resolve short names to exact `provider/model-id` values via `omp models`. `-p` reads the prompt from stdin.
   - Start: `sdir=$(mktemp -d)`; write the brief to `$sdir/brief.md`; run in the background `omp -p --model <tier> [--thinking <effort>] --cwd "<tree>" --session-dir "$sdir" < "$sdir/brief.md" > "$sdir/out.log" 2>&1`. Add `--thinking <effort>` only when the tier effort is set.
   - Finished when the process exits; its report is `$sdir/out.log`.
   - Send findings to the same subagent: write them to `$sdir/findings.md`; run `omp -p --continue --model <tier> [--thinking <effort>] --cwd "<tree>" --session-dir "$sdir" < "$sdir/findings.md" > "$sdir/out.log" 2>&1`.
   - Escalation: new `sdir` with the new tier. Delete each `sdir` once its task is `done` or `blocked`.
4. Claude Code subagent tool (selected above): set its `model` parameter to the tier model's short name (`haiku`, `sonnet` or `opus`). A full id maps to the family it names (e.g. `anthropic/claude-sonnet-5-5` -> `sonnet`). A non-Claude id -> use the default model and note it in the task's PROGRESS.md Note. Tier effort set -> pass it as the tool's `effort` parameter; if the tool has no `effort` parameter or does not offer that level, launch without it and note it in the Note. The brief's Working directory tells the subagent where to run.
5. Other harnesses: if the host has a subagent tool but cannot select models or efforts, use its default and note it in the task's PROGRESS.md Note. If it has no subagent tool, report that `xwf run` needs a launcher.

Record the launcher, actual model and effort (if any) in the task's PROGRESS.md Model column (e.g. `codex-agent/gpt-6-luna`, `omp-task/sonnet:high`, `omp-cli/sonnet`).

## Output checks

Test, build and install output is read by a CHORE subagent, not by the orchestrator. This applies to every command xwf runs and must judge: the review Verify and the `--parallel` integration Verify (`stages/run.md`), the bootstrap install (`reference/worktrees.md`), and the full suite in `stages/finish.md`.

1. Run the command yourself in its directory, output to a log: `log=$(mktemp); (<command>) > "$log" 2>&1; echo "exit=$? lines=$(wc -l < "$log")"`.
2. The exit code is the verdict. Non-zero is a failure whatever a summary says; a subagent report never turns it into a pass.
3. 40 lines or fewer -> read the log yourself. Longer -> launch one subagent at the CHORE tier with the brief below (same launcher rules as tasks; omp task tool: `agent: xwf-chore`; no PROGRESS.md row) and wait for its report. Use the report as the command's output, e.g. as review findings. The launch fails -> read the log's last 80 lines yourself.
4. Exit 0 with `RAN: nothing` -> the command checked nothing; treat it as a failure (for a task's Verify: a `task` failure, Verify is broken).
5. Delete the log afterwards.

```
## Goal
Check the output of `<command>` (exit code <code>) and report what it shows.

## Working directory
<absolute path the command ran in>

## Log file
<absolute path of the log>

## Rules
- Read the log, and source files it points to when needed. Edit nothing; run no commands.
- Quote error lines verbatim; never paraphrase or invent them.
- Report at most 40 lines, exactly in this form:
  RESULT: pass | fail
  RAN: <what ran, e.g. "212 tests, 3 skipped" or "build of 4 packages"; "nothing" when no test or target ran>
  FAILURES: <per failing test or error: its name or file:line, then its key lines verbatim; or "none">
  WARNINGS: <up to 5 warnings, verbatim; or "none">
```
