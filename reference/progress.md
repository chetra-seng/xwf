# PROGRESS.md

Orchestrator-only file. Subagents never read or write it. Update on every status change.

Table: `| ID | Status | Model | Attempts | Note |`

- ID: task ID from TASKS.md.
- Status: one of the values below.
- Model: model that ran the latest attempt.
- Attempts: failed attempts, running total across model levels (per-level count is in Note).
- Note: see below.

## Status values
- `todo`: not started, or sent back after a failed review.
- `in-progress`: a subagent is working on it.
- `review`: subagent finished; orchestrator is reviewing.
- `done`: review passed and committed.
- `blocked`: cannot proceed; reason in Note.

## Note
- Review findings for the next attempt.
- Blocker reason when `blocked`.
- `skipped (blocked by T3)` for dependents of a blocked task; status stays `blocked`.
- Commit sha when `done`, e.g. `commit a1b2c3d`.
- Model fallback when the harness could not select the tier model.
