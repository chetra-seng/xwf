# xwf finish

Goal: verify the whole feature, merge `feature_branch` back into its base branch `feature_base`, and close its trackers.

## Preconditions

- Every row in `<dir>/PROGRESS.md` is `done`. Otherwise list the open rows (ID, status, Note) and stop; name `xwf run <slug>`.
- `worktree_exists=yes` and `git -C <worktree> branch --show-current` is `feature_branch`. Otherwise refuse; name `xwf` (offers to restore the worktree).
- `feature_base` exists as a local branch (`git show-ref --verify refs/heads/<feature_base>`). Otherwise refuse: the base branch was deleted or renamed. Ask which branch to merge into, then `git config branch.<feature_branch>.xwfBase <new base>` and re-run `bash scripts/resolve.sh <slug>`.
- `git status --porcelain` in `worktree` shows nothing except tracker files in `dir`. Otherwise refuse, list the files, tell the user to commit/stash/discard.

All steps run in `worktree` unless stated otherwise.

## Steps

1. Run the project's full test suite once (command from the manifest, README, or CI config).
2. Failures -> report them; propose fix tasks (rows per `stages/plan.md`); after user confirmation append them to `TASKS.md` and as `todo` rows to `PROGRESS.md` (`reference/progress.md`). Stop; name `xwf run <slug>`.
3. Take the merge lock (`reference/worktrees.md`, "Merge lock"). From here on, release it whenever finish ends, success or not.
4. Refresh the base branch (`reference/worktrees.md`, "Refresh the base branch") for `feature_base`.
5. `git rebase <feature_base>`. Conflicts: resolve only mechanical ones (e.g. regenerate a lockfile with the package manager); otherwise `git rebase --abort`, release the lock, report the conflicting files, ask the user.
6. HEAD changed in step 5 -> rerun the full suite. Failures -> fix tasks as in step 2, release the lock, stop.
7. Ask before merging. Name the target (`merge into <feature_base>`), show `git log --oneline <feature_base>..<feature_branch>` and the method:
   - default `git merge --ff-only <feature_branch>`;
   - `--no-ff` if first-parent history of `feature_base` shows merge commits of feature branches;
   - push the branch for a PR into `feature_base` if the repo merges via PRs (push only this branch, only on yes). Tracked mode: do step 8 before pushing. Then skip step 9, release the lock (step 10), and do step 11 only after the user confirms the PR is merged.
   Never merge without an explicit yes, also under `xwf auto`. Declined -> release the lock, stop.
8. Tracked mode: set the first line of `SPEC.md` to `Status: finished` and commit the tracker updates by explicit path on `feature_branch` (repo convention), before merging.
9. Merge into `feature_base`. Never switch the branch of an existing checkout.
   - `feature_base` checked out in some worktree (`git worktree list --porcelain`): merge there. That checkout dirty -> refuse, ask.
   - Not checked out anywhere: `git -C <main_root> worktree add <worktree>-merge <feature_base>`, merge there, then `git worktree remove <worktree>-merge`.
   - `feature_base` moved meanwhile (not fast-forward) -> back to step 4.
10. Release the merge lock.
11. Ask before removing the worktree and branch (`reference/worktrees.md`, "Removing worktrees"), including leftover `xwf-task/<slug>/*` worktrees and branches.
    - Untracked mode: the trackers live only in the worktree. First offer to copy `dir` to `<main_root>/.workflow/<slug>/` with `SPEC.md` set to `Status: finished`.
    - Declined -> keep them; untracked mode: set `Status: finished` in `<dir>/SPEC.md` in place.
12. Never push unless asked; never force-push.
13. Final report: what was built (against SPEC acceptance criteria), commits (shas), merge method and target, verification run (command and result), what was removed or kept.

Next: none (feature finished).
