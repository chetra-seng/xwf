# xwf finish

Goal: verify the whole feature and close its trackers.

Precondition: every row in `<dir>/PROGRESS.md` is `done`. Otherwise list the open rows (ID, status, Note) and stop; name `/xwf run <slug>`.

## Steps

1. Run the project's full test suite once (command from the manifest, README, or CI config).
2. Failures -> report them; propose fix tasks (rows per `stages/plan.md`); after user confirmation append them to `TASKS.md` and as `todo` rows to `PROGRESS.md`. Do not finish; name `/xwf run <slug>`.
3. Tracked mode: keep `.workflow/<slug>/` as history. Set the first line of `SPEC.md` to `Status: finished` (closes the feature). Commit the tracker updates by explicit path (repo convention).
4. Untracked mode: ask the user, then on confirmation delete the feature's tracker files:
   - root layout: `REQUEST.md`, `SPEC.md`, `TASKS.md`, `PROGRESS.md` at the repo root;
   - workflow layout: `.workflow/<slug>/`.
   Declined -> set the first line of `SPEC.md` to `Status: finished` and leave the files.
5. Final report: what was built (against SPEC acceptance criteria), commits (shas), verification run (command and result).

Next: none (feature finished).
