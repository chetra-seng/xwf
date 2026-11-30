# Difficulty levels

| Level | Criteria | Model |
|---|---|---|
| LOW | Mechanical, single file, no design choice: add a field, rename, text/doc change, simple mapping | Claude Haiku |
| MID | Multi-file feature following existing patterns: new endpoint/screen/command with its tests | Claude Sonnet |
| HIGH | New design or cross-cutting: schema/data migration, auth/security, shared/core modules, external integrations, concurrency, performance | Claude Opus |

- When unsure, pick the higher level.

## Selecting the model per harness
- Claude Code: set the subagent tool's `model` parameter to `haiku`, `sonnet`, or `opus`.
- omp: spawn the subagent, then set its model through the harness's per-agent model setting to the permitted value that maps to the tier.
- Harness cannot select models: use the default model and note it in the task's PROGRESS.md Note.
