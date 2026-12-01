# xwf

Router for bare `xwf`.

## Dispatch

Dispatch on the first word of the arguments the user passed:

- `init`, `feature`, `auto`, `plan`, `run`, `review`, `finish`, `config`, `setup` -> read `stages/<word>.md` and follow it with the remaining arguments.
- Empty -> status (below).
- Anything else -> treat all arguments as a feature request; read `stages/feature.md` and follow it.

## Status

1. Run `bash scripts/resolve.sh`. On an `error=` line, stop and report it. `setup=no` or non-empty `legacy_branches` -> stop as CORE.md says. `mode=unset` -> read `stages/init.md` first.
2. For each slug in `features`: run `bash scripts/resolve.sh <slug>` and detect its stage per CORE.md "Stage detection". Skip `closed`.
3. No open features -> ask the user for a request; continue with `stages/feature.md`.
4. Report one table:

   | slug | stage | branch | base | worktree | next command |
   |---|---|---|---|---|---|

   `branch` is `feature_branch`, or `-` if `feature_branch_exists=no`; `base` is `feature_base` (where `xwf finish` merges), or `-`; `worktree` is the path, or `missing`. Next command per stage: spec -> continue the interview/approval in the worktree (`stages/feature.md` steps 8-11), plan -> `xwf plan <slug>`, run -> `xwf run <slug>`, finish -> `xwf finish <slug>`, blocked -> `xwf run <slug>` after resolving.
5. Below the table, list blocker reasons for `blocked` features (ID + Note from PROGRESS.md).
6. `worktree missing` -> offer to restore it: ask, then `git -C <main_root> worktree add <worktree> <feature_branch>`.
7. Ask which feature to continue (skip the question if only one), then read that stage's file and follow it with the slug.
