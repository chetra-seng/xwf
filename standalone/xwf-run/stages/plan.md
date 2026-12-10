# xwf plan

Goal: split an approved spec into `TASKS.md` and create `PROGRESS.md`.

Precondition: `<dir>/SPEC.md` first line is `Status: approved`. Otherwise refuse and name the command to run instead (`xwf feature <request>`, or bare `xwf` to continue the interview). If `TASKS.md` already exists, refuse and name `xwf run <slug>`. `feature_branch_exists=yes` with `worktree_exists=no` (`bash scripts/resolve.sh <slug>`) -> refuse and name `xwf` (offers to restore the worktree).

Plan creates no branch or worktree. A feature not run yet (`feature_branch_exists=no`) is planned against the main checkout, and only its tracker files in `dir` are written. A feature that already has a worktree (started by an older xwf) is planned inside `worktree`.

## Steps

1. Read `<dir>/SPEC.md` and the code it touches (in the main checkout, or in `worktree` when it exists).
2. Split the spec into tasks. Fill `templates/TASKS.md` into `<dir>/TASKS.md`; remove the example row. Columns exactly: `| ID | Title | Level | Depends on | Files | Acceptance | Verify |`.
   - ID: `T1`, `T2`, ... in dependency order.
   - Size each task so one subagent can finish it in one pass.
   - Level: per `reference/difficulty.md` (`CHORE`, `LOW`, `MID`, `HIGH`). When unsure, pick the higher level.
   - Depends on: comma-separated IDs, or `-`.
   - Files: every file the task may create or edit. A task that adds, removes or changes dependencies lists both the manifest and its lockfile (pairs in `reference/files.md`).
   - Acceptance: testable criteria, traceable to the numbered SPEC acceptance criteria.
   - Verify: take commands from the project's own manifest, README, or CI config. Use the narrowest command that covers the task (single module or test file). Never the full suite per task.
3. Within-feature overlap: no two tasks without a dependency path between them may share a file (`xwf run --parallel` runs them at once). If sharing is unavoidable, add a dependency.
4. Cross-feature overlap: for every other slug in `features`, resolve its `dir` (`bash scripts/resolve.sh <other>`) and read its `TASKS.md` (none -> "not planned yet"). Intersect its Files with this plan. Also flag explicitly, even if only one side lists them: the same migrations directory (numbering/heads clash: Flyway `V<N>__`, Django `NNNN_`, Alembic heads, `schema.rb`/`structure.sql`), lockfiles, dependency manifests, and the hot spots in `reference/files.md`. Warn with a table `| Feature | File | Why |`; ask to continue or adjust. Under `stages/auto.md`: no question, include the table in the final report.
5. Fill `templates/PROGRESS.md` into `<dir>/PROGRESS.md` with one row per task: `| <ID> | todo | <model for Level> | 0 | 0 | |`.
6. Show the TASKS.md table to the user and ask for approval. Under `stages/auto.md`, skip the question and continue.
   - Changes requested -> edit `TASKS.md` and `PROGRESS.md`, show again, ask again.
7. Tracked mode with `worktree_exists=yes`: stage exactly `<dir>/TASKS.md` and `<dir>/PROGRESS.md` by explicit path and commit them (`docs: plan for <slug>`, or the repo's convention). Otherwise commit nothing: `xwf run` commits the trackers when it creates the worktree (tracked mode). Untracked mode: never stage them.

Next: `xwf run <slug>` (add `--auto` to run unattended, `--parallel` to run independent tasks in task worktrees). The first run creates the branch and worktree. Several planned features: `xwf run <slug> <slug>`, or bare `xwf run` to pick from all of them.
