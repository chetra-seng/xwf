# xwf plan

Goal: split an approved spec into `TASKS.md` and create `PROGRESS.md`.

Precondition: `<dir>/SPEC.md` first line is `Status: approved`. Otherwise refuse and name the command to run instead (`/xwf feature <request>` or `/xwf <slug>` to continue the interview). If `TASKS.md` already exists, refuse and name `/xwf run <slug>`.

## Steps

1. Read `<dir>/SPEC.md` and the code it touches.
2. Split the spec into tasks. Fill `templates/TASKS.md` into `<dir>/TASKS.md`; remove the example row. Columns exactly: `| ID | Title | Level | Depends on | Files | Acceptance | Verify |`.
   - ID: `T1`, `T2`, ... in dependency order.
   - Size each task so one subagent can finish it in one pass.
   - Level: per `reference/difficulty.md` (`LOW`, `MID`, `HIGH`). When unsure, pick the higher level.
   - Depends on: comma-separated IDs, or `-`.
   - Files: every file the task may create or edit.
   - Acceptance: testable criteria, traceable to the numbered SPEC acceptance criteria.
   - Verify: take commands from the project's own manifest, README, or CI config. Use the narrowest command that covers the task (single module or test file). Never the full suite per task.
3. Check file overlap: no two tasks that can run in the same round may share a file. If sharing is unavoidable, add a dependency between them.
4. Fill `templates/PROGRESS.md` into `<dir>/PROGRESS.md` with one row per task: `| <ID> | todo | <model for Level> | 0 | |`.
5. Show the TASKS.md table to the user and ask for approval. Under `stages/auto.md`, skip the question and continue.
   - Changes requested -> edit `TASKS.md` and `PROGRESS.md`, show again, ask again.
6. Tracked mode only: `git add` exactly `<dir>/TASKS.md` and `<dir>/PROGRESS.md` and commit them (`docs: plan for <slug>`, or the repo's convention). Untracked mode: never stage them.

Next: `/xwf run <slug>` (or `/xwf run --auto <slug>`).
