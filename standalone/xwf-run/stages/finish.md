# xwf finish

Goal: verify the whole feature, merge `xwf/<slug>` into `default_branch`, and close its trackers.

## Preconditions

- Every row in `<dir>/PROGRESS.md` is `done`. Otherwise list the open rows (ID, status, Note) and stop; name `xwf run <slug>`.
- `worktree_exists=yes` and `git -C <worktree> branch --show-current` is `xwf/<slug>`. Otherwise refuse; name `xwf` (offers to restore the worktree).
- `git status --porcelain` in `worktree` shows nothing except tracker files in `dir`. Otherwise refuse, list the files, tell the user to commit/stash/discard.

All steps run in `worktree` unless stated otherwise.

## Steps

1. Run the project's full test suite once (command from the manifest, README, or CI config).
2. Failures -> report them; propose fix tasks (rows per `stages/plan.md`); after user confirmation append them to `TASKS.md` and as `todo` rows to `PROGRESS.md` (`reference/progress.md`). Stop; name `xwf run <slug>`.
3. Take the merge lock (`reference/worktrees.md`, "Merge lock"). From here on, release it whenever finish ends, success or not.
4. Refresh the default branch (`reference/worktrees.md`, "Refresh the default branch").
5. `git rebase <default_branch>`. Conflicts: resolve only mechanical ones (e.g. regenerate a lockfile with the package manager); otherwise `git rebase --abort`, release the lock, report the conflicting files, ask the user.
6. HEAD changed in step 5 -> rerun the full suite. Failures -> fix tasks as in step 2, release the lock, stop.
7. Ask before merging. Show `git log --oneline <default_branch>..xwf/<slug>` and the method:
   - default `git merge --ff-only xwf/<slug>`;
   - `--no-ff` if first-parent history of `default_branch` shows merge commits of feature branches;
   - push the branch for a PR if the repo merges via PRs (push only this branch, only on yes). Tracked mode: do step 8 before pushing. Then skip step 9, release the lock (step 10), and do step 11 only after the user confirms the PR is merged.
   Never merge without an explicit yes, also under `xwf auto`. Declined -> release the lock, stop.
8. Tracked mode: set the first line of `SPEC.md` to `Status: finished` and commit the tracker updates by explicit path on `xwf/<slug>` (repo convention), before merging.
9. Merge in the checkout that has `default_branch` checked out (`git worktree list --porcelain`; none -> `main_root` after `git -C <main_root> switch <default_branch>`, ask first). That checkout dirty -> refuse, ask. `default_branch` moved meanwhile (not fast-forward) -> back to step 4.
10. Release the merge lock.
11. Ask before removing the worktree and branch (`reference/worktrees.md`, "Removing worktrees"), including leftover `xwf-task/<slug>/*` worktrees and branches.
    - Untracked mode: the trackers live only in the worktree. First offer to copy `dir` to `<main_root>/.workflow/<slug>/` with `SPEC.md` set to `Status: finished`.
    - Declined -> keep them; untracked mode: set `Status: finished` in `<dir>/SPEC.md` in place.
12. Never push unless asked; never force-push.
13. Final report: what was built (against SPEC acceptance criteria), commits (shas), merge method and target, verification run (command and result), what was removed or kept.

Next: none (feature finished).
