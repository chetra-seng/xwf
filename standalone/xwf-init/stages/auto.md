# xwf auto

Usage: `xwf auto <request>... [--no-gate]`. Runs feature -> plan -> run --auto --finish without stopping between stages. Several requests (quoted strings or file paths, parsed as in `stages/feature.md` step 1) -> one feature each.

Lazy loading: read each stage file only when that stage starts, not up front.

## Steps

1. Parse the arguments the user passed: the requests (per `stages/feature.md` step 1), and the optional `--no-gate` flag.
2. Read and run `stages/feature.md` with the requests (writes each spec in the main checkout; no branch or worktree yet). Several requests -> it confirms the list, slugs and prefix once, then writes each spec in turn, so every gate comes before any feature is planned and the rest runs unattended.
   - Default: keep the spec-approval gate (the approval step of `stages/feature.md`). It is the only point where the user shapes the result; wait for explicit approval.
   - `--no-gate`: skip the gate and set `Status: approved` directly. Use only for small, well-defined changes. State the risk once (the spec is built on assumptions the user has not reviewed), then continue without asking.
3. For each feature, in the confirmed order, read and run `stages/plan.md`. Do not ask for plan approval; keep the cross-feature warnings for the final report.
4. Read and run `stages/run.md` with `--auto --finish` and every planned slug, in the confirmed order. It creates each feature's branch and worktree, then either starts a tuios session per feature (each runs `xwf run --auto --finish <slug>` and reports on its own) or runs the features here one after the other.
   - `--auto` behaviour: blocked tasks are marked `blocked`, dependents get Note `skipped (blocked by <ID>)`, independent tasks continue. Do not stop to ask. A blocked feature does not stop the others.
   - `--finish`: a feature whose rows are all `done` continues into `stages/finish.md`. Finish still asks before merging and before removing the worktree, branch, or untracked tracker files; with `auto_pr=true` it opens a pull request without asking. If any row is `blocked`, finish is skipped.
5. Every other stop in the stages is replaced by the `--auto` behaviour of run. Do not report between stages or between features.
6. End with one final report, one section per feature:
   - slug, branch `feature_branch` (base `feature_base`), worktree path, and its tuios session when it runs in one (its results are reported there);
   - cross-feature warnings from plan;
   - done tasks (with commit shas);
   - blocked tasks with reasons;
   - tasks skipped due to blocked dependencies;
   - verification run (commands and results);
   - merge result or pull request URL, or why finish was skipped.

Next: per feature, if anything is blocked, `xwf run <slug>` after resolving the blockers; otherwise none (feature finished).
