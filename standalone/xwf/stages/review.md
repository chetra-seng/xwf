# xwf review

Usage: `xwf review [task-id] [slug]`. Goal: re-check a task or the whole feature against its criteria.

Precondition: `<dir>/TASKS.md` and `<dir>/PROGRESS.md` exist (otherwise refuse and name `xwf plan <slug>`); `worktree_exists=yes` and it is on `feature_branch` (otherwise refuse: `feature_branch_exists=no` means the feature has not run yet, name `xwf run <slug>`; else name `xwf`). Run everything inside `worktree`.

## Steps

With a task id:

1. The task status must be `review` or `done`. Otherwise refuse and name `xwf run <slug>`.
2. Read the task row in `TASKS.md`. Get its diff: its commit from Note, or the working changes to its Files (under `xwf run --parallel` these may live in its task worktree `<worktree>-<ID>`).
3. Check every acceptance criterion against the diff. A lockfile change the package manager produced is fine when its manifest is in Files (`reference/files.md`). Run the Verify command yourself.
4. Record the result in the task's Note in `PROGRESS.md`.
   - Pass -> leave status (set `done` if it was `review`).
   - `agent` failure (implementation wrong or incomplete) -> `todo`, findings in Note for the next run.
   - `task` failure (the task itself is wrong: Verify broken, criteria contradict, needs a file outside Files, missing dependency) -> `blocked`, Note `task: <problem> -> <proposed TASKS.md row fix>`.
5. Tracked mode: commit `<dir>/PROGRESS.md` staged by explicit path, using the repo's convention.

Without a task id:

1. Collect the whole feature diff: all task commits (shas in Note) plus working changes to task Files.
2. Check it against every numbered acceptance criterion in `SPEC.md`.
3. Report gaps to the user, each as a proposed new task row (`ID`, Title, Level, Depends on, Files, Acceptance, Verify), following `stages/plan.md` rules.
4. Only after user confirmation: append the rows to `TASKS.md` and matching rows `| <ID> | todo | <model> | 0 | 0 | |` to `PROGRESS.md`. Tracked mode: stage both by explicit path and commit.

Next: `xwf run <slug>` if any row is `todo`; resolve `blocked` rows first; otherwise `xwf finish <slug>`.
