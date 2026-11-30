# Difficulty levels

| Level | Criteria | Model |
|---|---|---|
| LOW | Mechanical, single file, no design choice: add a field, rename, text/doc change, simple mapping | Claude Haiku |
| MID | Multi-file feature following existing patterns: new endpoint/screen/command with its tests | Claude Sonnet |
| HIGH | New design or cross-cutting: schema/data migration, auth/security, shared/core modules, external integrations, concurrency, performance | Claude Opus |

- When unsure, pick the higher level.

## Selecting the model per harness
- Claude Code: set the subagent tool's `model` parameter to `haiku`, `sonnet`, or `opus`.
- omp: pass the tier's exact `provider/model-id` as the task call's `model` (the task tool lists the approved models when per-call selection is on). This needs `task.perCallModel: on` and the model set as a `modelRoles` value in the user's global omp config. Alternatively use a user-tagged `m<N>` agent (`^provider/model` in the user's message) as the task `agent`. Never edit omp config yourself.
- Harness cannot select models: use the default model and note it in the task's PROGRESS.md Note.
