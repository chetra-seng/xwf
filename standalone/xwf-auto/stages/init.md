# xwf init

Usage: `xwf init [track | ignore-local | ignore-team]`. Goal: settle tracker layout and git mode. Runs automatically (without a value) when `bash scripts/resolve.sh` reports `mode=unset`. Safe to re-run.

Values (each is one of the options in step 5):

- `track` -> option 1: tracker files are committed with the feature.
- `ignore-local` -> option 2: ignored only on this machine (`info/exclude`); nothing committed.
- `ignore-team` -> option 3: ignored for everyone (`.gitignore`, committed).

Any other value -> list these three with their meaning and ask which one; do not guess.

## Steps

1. Run `bash scripts/resolve.sh` from inside the target repo. On an `error=` line, stop and report it.
2. `layout=root` -> ask nothing. Report: "root layout, untracked (ignored by <ignore_source>)". A value was passed -> say it has no effect here because that rule already ignores the trackers. Stop.
3. `mode=tracked` or `mode=untracked` -> report the layout, mode, and `ignore_source` (if any). Change nothing. A value was passed that does not match the mode (`track` vs `untracked`, `ignore-*` vs `tracked`) -> say init does not switch modes and name what sets the current one (`ignore_source`, or the committed `.workflow/.gitkeep`). Stop.
4. `mode=unset` -> options 1 and 3 commit on the current branch. If `base_branch` is set and differs from `branch`, warn that new features start from `base_branch` and will not see this commit until it is merged there; ask whether to continue here or switch first.
5. A value was passed -> apply its option without asking. Otherwise ask the user exactly one question with these three options:
   1. Track in git: run `mkdir -p .workflow && touch .workflow/.gitkeep` at `root`, then `git add .workflow/.gitkeep` and commit only that file (message `chore: add xwf tracker directory`, or the repo's convention).
   2. Ignore just for me: append the line `.workflow/` to the exclude file at `git rev-parse --git-path info/exclude` unless that line is already present. It is shared by all worktrees of the repo. Commit nothing.
   3. Ignore for the team: append the line `.workflow/` to `.gitignore` unless that line is already present, then `git add .gitignore` and commit only `.gitignore` (message `chore: ignore xwf tracker directory`, or the repo's convention).
6. Re-run `bash scripts/resolve.sh` and confirm the expected mode: option 1 -> `tracked`; options 2 and 3 -> `untracked`.
7. Mode differs from expected -> show `ignore_source` and explain the cause and fix. Example: a global rule ignores `SPEC.md` at any depth, so tracking is impossible. Fixes:
   - anchor the global pattern as `/SPEC.md` (matches only the repo root), or
   - add the negation `!.workflow/**` to the repo `.gitignore`.
   Do NOT edit the user's global git config. Let the user choose and apply the fix, then repeat step 6.
8. Report the final layout and mode.

Next: continue with the stage that triggered init, or `xwf feature <request>`.
