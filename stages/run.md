# xwf run

Usage: `/xwf run [--auto] [slug]`. Goal: execute the tasks in `TASKS.md` through subagents, reviewing each one.

Precondition: `<dir>/TASKS.md` and `<dir>/PROGRESS.md` exist. Otherwise refuse and name `/xwf plan <slug>`.

## Steps

1. Resume from `PROGRESS.md`. Rows `in-progress` with no live subagent -> set to `todo` (keep Attempts). Rows `review` -> review the working changes to their Files (step 4). Rows `done` stay done. Rows `blocked`: without `--auto`, show the blocker and ask the user before continuing.
2. Start a round: pick every `todo` task whose dependencies are all `done` and whose Files do not overlap any running task. Concurrency cap: 4 running tasks.
3. For each picked task:
   - Select the model from its Level and the launcher via `reference/difficulty.md` (omp first, Claude Code if omp is not installed).
   - Set status `in-progress`, Model, and update `PROGRESS.md`.
   - Launch a subagent with the brief below. Subagents never see this skill; the brief must be self-contained.
4. Review each task as soon as its subagent finishes (do not wait for the round). Set status `review`.
   - Check every acceptance criterion against the diff of the task's files.
   - Check no file outside Allowed files changed.
   - Run the Verify command yourself.
5. Pass:
   - Set status `done`.
   - Commit only that task's files (plus `<dir>/TASKS.md` and `<dir>/PROGRESS.md` in tracked mode), staged by explicit path, using the repo's commit convention. One commit per task. Commits are serialized by the orchestrator; never commit in parallel.
   - Record the commit sha in Note.
6. Fail:
   - Attempts +1. Write the findings to Note, prefixed with the model level (e.g. `MID #2: ...`).
   - Fewer than 2 failed attempts at the current level -> send concrete findings back to the same subagent; set `in-progress`; return to step 4 when it finishes.
   - 2 failed attempts at the current level -> escalate one level (LOW -> MID -> HIGH): new subagent with the new model and a fresh brief including all prior findings. Update Model. Attempts keeps the running total across levels.
   - Failed attempt at HIGH after 2 tries -> status `blocked`, reason in Note.
7. On `blocked`:
   - Without `--auto`: let running tasks finish and be reviewed, start nothing new, stop and ask the user (show the task, reason, and findings).
   - With `--auto`: keep it `blocked`; for every task that depends on it (directly or transitively) set status `blocked` with Note `skipped (blocked by <ID>)`; continue all independent tasks. Do not ask.
8. Start the next round whenever a slot frees. Repeat until no `todo` task can start.
9. Update `PROGRESS.md` on every status change. Only the orchestrator writes `PROGRESS.md`, `TASKS.md`, `SPEC.md`.
10. Worktrees: not used by default. Mention them to the user as an option only if file overlap serializes most tasks.
11. Final report: done tasks (commit shas), blocked tasks with reasons, skipped tasks, verify commands run and results.

## Subagent brief

Fill every section; paste content, do not reference tracker paths.

```
## Goal
<ID>: <Title>
<one or two sentences from the task row>

## Spec excerpt
<only the relevant SPEC.md sections, pasted verbatim>

## Allowed files
- <path>
- <path>
Edit or create only these files.

## Acceptance criteria
1. <criterion>
2. <criterion>

## Verify command
<narrowest command from the task row>
Run it and make it pass.

## Rules
- Follow the existing code conventions; do not create new conventions.
- Do not touch REQUEST.md, SPEC.md, TASKS.md, PROGRESS.md, or anything under .workflow/.
- Do not commit; do not stage.
- When done, report: the list of changed files, and the full output of the verify command.

## Prior findings
<only on retry or escalation: findings from previous attempts; otherwise omit>
```

Next: `/xwf finish <slug>` when all rows are `done`; otherwise resolve blockers and run `/xwf run <slug>` again.
