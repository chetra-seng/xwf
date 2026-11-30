# xwf auto

Usage: `/xwf auto <request> [--no-gate]`. Runs feature -> plan -> run --auto -> finish without stopping between stages.

## Steps

1. Parse the arguments the user passed: request text, and the optional `--no-gate` flag.
2. Run `stages/feature.md` with the request.
   - Default: keep the spec-approval gate (step 8 of `stages/feature.md`). It is the only point where the user shapes the result; wait for explicit approval.
   - `--no-gate`: skip the gate and set `Status: approved` directly. Use only for small, well-defined changes. State the risk once (the spec is built on assumptions the user has not reviewed), then continue without asking.
3. Run `stages/plan.md`. Do not ask for plan approval.
4. Run `stages/run.md` with `--auto` behaviour: blocked tasks are marked `blocked`, dependents get Note `skipped (blocked by <ID>)`, independent tasks continue. Do not stop to ask.
5. Run `stages/finish.md` if all rows are `done`. Finish still asks before deleting untracked tracker files. If any row is `blocked`, skip finish.
6. Every other stop in the stages is replaced by the `--auto` behaviour of run. Do not report between stages.
7. End with one final report:
   - done tasks (with commit shas);
   - blocked tasks with reasons;
   - tasks skipped due to blocked dependencies;
   - verification run (commands and results).

Next: if anything is blocked, `/xwf run <slug>` after resolving the blockers; otherwise none (feature finished).
