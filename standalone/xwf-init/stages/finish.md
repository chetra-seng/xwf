# xwf finish

Goal: verify the whole feature, then merge `feature_branch` back into its base branch `feature_base` or open a pull request into it, and close its trackers.

## Preconditions

- `<dir>/SPEC.md` is `Status: finished` (stage `pr`: a pull request was opened, or cleanup was declined) -> follow "After a pull request" below instead.
- Every row in `<dir>/PROGRESS.md` is `done`. Otherwise list the open rows (ID, status, Note) and stop; name `xwf run <slug>`.
- `worktree_exists=yes` and `git -C <worktree> branch --show-current` is `feature_branch`. Otherwise refuse; name `xwf` (offers to restore the worktree).
- `feature_base` exists as a local branch (`git show-ref --verify refs/heads/<feature_base>`). Otherwise refuse: the base branch was deleted or renamed. Ask which branch to merge into, then `git config branch.<feature_branch>.xwfBase <new base>` and re-run `bash scripts/resolve.sh <slug>`.
- `git status --porcelain` in `worktree` shows nothing except tracker files in `dir`. Otherwise refuse, list the files, tell the user to commit/stash/discard.
- `auto_pr=true` -> `command -v gh` and `gh auth status` succeed. Otherwise refuse: auto PR needs the GitHub CLI, installed and logged in (`gh auth login`); or turn it off with `xwf config autoPr false`.

All steps run in `worktree` unless stated otherwise.

## Steps

1. Run the project's full test suite once (command from the manifest, README, or CI config); judge its output per `reference/difficulty.md`, "Output checks".
2. Failures -> report them; propose fix tasks (rows per `stages/plan.md`); after user confirmation append them to `TASKS.md` and as `todo` rows to `PROGRESS.md` (`reference/progress.md`). Stop; name `xwf run <slug>`.
3. Take the merge lock (`reference/worktrees.md`, "Merge lock"). From here on, release it whenever finish ends, success or not.
4. Refresh the base branch (`reference/worktrees.md`, "Refresh the base branch") for `feature_base`.
5. `git rebase <feature_base>`. Conflicts: resolve only mechanical ones (e.g. regenerate a lockfile with the package manager); otherwise `git rebase --abort`, release the lock, report the conflicting files, ask the user. The branch was pushed before (`git rev-parse --abbrev-ref <feature_branch>@{upstream}` succeeds) -> skip the rebase: never rewrite pushed commits.
6. HEAD changed in step 5 -> rerun the full suite ("Output checks" as in step 1). Failures -> fix tasks as in step 2, release the lock, stop.
7. Choose how the feature lands:
   - `auto_pr=true` -> open a pull request ("Pull request" below) without asking; the setting is the user's yes.
   - Otherwise ask before merging. Name the target (`merge into <feature_base>`), show `git log --oneline <feature_base>..<feature_branch>` and the method:
     - default `git merge --ff-only <feature_branch>`;
     - `--no-ff` if first-parent history of `feature_base` shows merge commits of feature branches;
     - a pull request into `feature_base` if the repo merges via PRs ("Pull request" below, only on yes).
   Never merge without an explicit yes, also under `xwf auto`. Declined -> release the lock, stop.
8. Tracked mode: set the first line of `SPEC.md` to `Status: finished` and commit the tracker updates by explicit path on `feature_branch` (repo convention), before merging.
9. Merge into `feature_base`. Never switch the branch of an existing checkout.
   - `feature_base` checked out in some worktree (`git worktree list --porcelain`): merge there. That checkout not clean (`reference/worktrees.md`, "Clean checkout") -> refuse, ask.
   - Not checked out anywhere: `git -C <main_root> worktree add <worktree>-merge <feature_base>`, merge there, then `git worktree remove <worktree>-merge`.
   - `feature_base` moved meanwhile (not fast-forward) -> back to step 4.
10. Release the merge lock.
11. Ask before removing the worktree and branch (`reference/worktrees.md`, "Removing worktrees"), including leftover `xwf-task/<slug>/*` worktrees and branches.
    - Untracked mode: the trackers live only in the worktree. First offer to copy `dir` to `<main_root>/.workflow/<slug>/` with `SPEC.md` set to `Status: finished`.
    - Declined -> keep them; untracked mode: set `Status: finished` in `<dir>/SPEC.md` in place.
12. Never push unless asked or `auto_pr=true`; never force-push.
13. Final report: what was built (against SPEC acceptance criteria), commits (shas), merge method and target (or the pull request URL), verification run (command and result), what was removed or kept.

## Pull request

Replaces steps 9 and 11.

1. Tracked mode: step 8 first, so the pushed branch carries `Status: finished`.
2. Remote: the remote of `feature_base`'s upstream; none -> `origin`; no `origin` -> ask which remote.
3. `git push -u <remote> <feature_branch>`, only this branch. Rejected (not a fast-forward) -> release the lock, report it, stop. Never force-push.
4. `gh pr view <feature_branch> --json url,state` shows an open pull request -> the push updated it. Otherwise `gh pr create --base <feature_base> --head <feature_branch> --title "<SPEC title>" --body-file <file>`, the body holding the SPEC Goal, the numbered acceptance criteria, and the tasks (ID, title, commit sha). `gh` fails (no GitHub remote, `feature_base` not on the remote, not logged in) -> release the lock, show its output, stop; the branch stays pushed.
5. Untracked mode: set the first line of `<dir>/SPEC.md` to `Status: finished`.
6. Release the merge lock (step 10). Keep the worktree and branch until the pull request is merged.
7. Final report (step 13) with the pull request URL. Next: `xwf finish <slug>` once it is merged, to remove the worktree and branch.

## After a pull request

For a feature whose `SPEC.md` is already `Status: finished` while `feature_branch` still exists.

1. `command -v gh` succeeds -> `gh pr view <feature_branch> --json url,state`:
   - `MERGED` -> refresh `feature_base` (`reference/worktrees.md`, "Refresh the base branch"), then step 11. A squash or rebase merge makes `git branch -d` refuse; ask before `-D` as "Removing worktrees" says.
   - `OPEN` -> report its URL; stop.
   - `CLOSED` -> report it was closed unmerged; ask whether to remove the worktree and branch (step 11) or keep them.
2. No `gh`, or no pull request for the branch -> `git merge-base --is-ancestor <feature_branch> <feature_base>` succeeds means it is merged: step 11. Otherwise say it is not merged and ask whether to remove it anyway (step 11) or keep it.

Next: none (feature finished), or `xwf finish <slug>` again once its pull request is merged.
