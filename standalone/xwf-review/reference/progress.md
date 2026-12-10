# PROGRESS.md

Orchestrator-only file. Subagents never read or write it. Update on every status change.

Table: `| ID | Status | Model | Level attempts | Total attempts | Note |`

New row: `| <ID> | todo | <model for Level> | 0 | 0 | |`.

- ID: task ID from TASKS.md.
- Status: one of the values below.
- Model: launcher, model and effort (if any) of the latest attempt (e.g. `omp-cli/sonnet`, `omp-task/opus:high`).
- Level attempts: failed `agent` attempts at the current level; reset to 0 on escalation and when a `task` fix is approved.
- Total attempts: failed `agent` attempts across all levels.
- `task` failures and integration conflicts count in neither.

## Status values
- `todo`: not started, or sent back after a failed review.
- `in-progress`: a subagent is working on it.
- `review`: subagent finished; orchestrator is reviewing.
- `done`: review passed and committed.
- `blocked`: cannot proceed; reason in Note.

## Note
- Review findings, prefixed `<LEVEL> #<n>:` (e.g. `MID #2: missing null check`).
- Task problems: `task: <problem> -> <proposed TASKS.md row fix>`; status `blocked`.
- Blocker reason when `blocked`.
- `skipped (blocked by T3)` for dependents of a blocked task; status stays `blocked`.
- `integration conflict; rerun on current feature branch` (`--parallel`).
- `kept uncommitted changes: <files>` after a resumed interrupted attempt.
- Commit sha when `done`, e.g. `commit a1b2c3d`.
- Model or effort fallback when the harness could not select the tier model or effort.
