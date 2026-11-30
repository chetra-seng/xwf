# xwf init

Goal: settle tracker layout and git mode. Runs automatically when `scripts/resolve.sh` reports `mode=unset`. Safe to re-run.

## Steps

1. Run `scripts/resolve.sh` from inside the target repo. On an `error=` line, stop and report it.
2. `layout=root` -> ask nothing. Report: "root layout, untracked (ignored by <ignore_source>)". Stop.
3. `mode=tracked` or `mode=untracked` -> report the layout, mode, and `ignore_source` (if any). Change nothing. Stop.
4. `mode=unset` -> ask the user exactly one question with these three options:
   1. Track in git: run `mkdir -p .workflow && touch .workflow/.gitkeep` at the repo root, then `git add .workflow/.gitkeep` and commit only that file (message `chore: add xwf tracker directory`, or the repo's convention).
   2. Ignore just for me: append the line `.workflow/` to `.git/info/exclude` (path from `git rev-parse --git-path info/exclude`) unless that line is already present. Commit nothing.
   3. Ignore for the team: append the line `.workflow/` to `.gitignore` unless that line is already present, then `git add .gitignore` and commit only `.gitignore` (message `chore: ignore xwf tracker directory`, or the repo's convention).
5. Re-run `scripts/resolve.sh` and confirm the expected mode: option 1 -> `tracked`; options 2 and 3 -> `untracked`.
6. Mode differs from expected -> show `ignore_source` and explain the cause and fix. Example: a global rule ignores `SPEC.md` at any depth, so tracking is impossible. Fixes:
   - anchor the global pattern as `/SPEC.md` (matches only the repo root), or
   - add the negation `!.workflow/**` to the repo `.gitignore`.
   Do NOT edit the user's global git config. Let the user choose and apply the fix, then repeat step 5.
7. Report the final layout and mode.

Next: continue with the stage that triggered init, or `/xwf feature <request>`.
