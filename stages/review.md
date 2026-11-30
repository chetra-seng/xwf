# xwf review

Usage: `/xwf review [task-id] [slug]`. Goal: re-check a task or the whole feature against its criteria.

Precondition: `<dir>/TASKS.md` and `<dir>/PROGRESS.md` exist. Otherwise refuse and name `/xwf plan <slug>`.

## Steps

With a task id:

1. The task status must be `review` or `done`. Otherwise refuse and name `/xwf run <slug>`.
2. Read the task row in `TASKS.md`. Get its diff (its commit from Note, or the working changes to its Files).
3. Check every acceptance criterion against the diff. Run the Verify command yourself.
4. Record findings in the task's Note in `PROGRESS.md`.
   - Pass -> leave status (set `done` if it was `review`).
   - Fail -> set status `todo`, findings in Note for the next run.
5. Tracked mode: commit `<dir>/PROGRESS.md` by explicit path using the repo's convention.

Without a task id:

1. Collect the whole feature diff: all task commits (shas in Note) plus working changes to task Files.
2. Check it against every numbered acceptance criterion in `SPEC.md`.
3. Report gaps to the user, each as a proposed new task row (`ID`, Title, Level, Depends on, Files, Acceptance, Verify), following `stages/plan.md` rules.
4. Only after user confirmation: append the rows to `TASKS.md` and matching `todo` rows to `PROGRESS.md`. Tracked mode: commit both by explicit path.

Next: `/xwf run <slug>` if any row is `todo`; otherwise `/xwf finish <slug>`.
