# xwf auto

Usage: `xwf auto <request>... [--no-gate]`. Runs feature -> plan -> run --auto -> finish without stopping between stages. Several requests (quoted strings or file paths, parsed as in `stages/feature.md` step 1) -> one feature each.

Lazy loading: read each stage file only when that stage starts, not up front.

## Steps

1. Parse the arguments the user passed: the requests (per `stages/feature.md` step 1), and the optional `--no-gate` flag.
2. Read and run `stages/feature.md` with the requests (creates the feature branch `<prefix><slug>` and its worktree per feature; all later stages of a feature run in its worktree). Several requests -> it confirms the list, slugs and prefix once, then writes each spec in turn, so every gate comes before any feature is planned and the rest runs unattended.
   - Default: keep the spec-approval gate (the approval step of `stages/feature.md`). It is the only point where the user shapes the result; wait for explicit approval.
   - `--no-gate`: skip the gate and set `Status: approved` directly. Use only for small, well-defined changes. State the risk once (the spec is built on assumptions the user has not reviewed), then continue without asking.
3. For each feature, in the confirmed order, finish steps 4-6 before starting the next. A blocked feature does not stop the others.
4. Read and run `stages/plan.md`. Do not ask for plan approval; include cross-feature warnings in the final report.
5. Read and run `stages/run.md` with `--auto` behaviour: blocked tasks are marked `blocked`, dependents get Note `skipped (blocked by <ID>)`, independent tasks continue. Do not stop to ask.
6. If all rows are `done`, read and run `stages/finish.md`. Finish still asks before merging and before removing the worktree, branch, or untracked tracker files. If any row is `blocked`, skip finish.
7. Every other stop in the stages is replaced by the `--auto` behaviour of run. Do not report between stages or between features.
8. End with one final report, one section per feature:
   - slug, branch `feature_branch` (base `feature_base`), worktree path;
   - done tasks (with commit shas);
   - blocked tasks with reasons;
   - tasks skipped due to blocked dependencies;
   - verification run (commands and results);
   - merge result, or why finish was skipped.

Next: per feature, if anything is blocked, `xwf run <slug>` after resolving the blockers; otherwise none (feature finished).
