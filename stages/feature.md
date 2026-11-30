# xwf feature

Goal: turn a request into an approved `SPEC.md`.

## Steps

1. Get the request, in this order:
   - request text from the arguments the user passed (after `feature`);
   - a path to an existing `REQUEST.md` in the arguments -> read it;
   - otherwise ask the user for the request.
2. Propose a slug: kebab-case, at most 4 words, matching `^[a-z0-9][a-z0-9-]*$`. Do not create anything yet; confirm the slug together with the first interview round (step 5).
3. Before asking anything, read the code relevant to the request (entry points, affected modules, existing patterns, tests).
4. Ask ONLY what the code cannot answer: scope, edge cases, tradeoffs, interface/API shape, data/migration changes, permissions. Batch questions, at most 5 per round, and give a recommended default for each.
5. First round includes the slug proposal. After the user replies:
   - Run `scripts/resolve.sh <slug>`.
   - Workflow layout: create `.workflow/<slug>/` (`dir`). If it already exists, stop and ask whether to resume it or choose another slug.
   - Root layout: if `features=root` and root `SPEC.md` is not `Status: finished` (a feature is already open at the root), refuse; tell the user to finish it first with `/xwf finish`. If it is finished, ask before overwriting the four root files.
   - Write `<dir>/REQUEST.md` with the user's request verbatim. No rewording, no summary.
6. Repeat question rounds until scope, edge cases, and acceptance are clear. Do not ask what the code answers.
7. Fill `templates/SPEC.md` into `<dir>/SPEC.md` with first line `Status: draft`. Acceptance criteria numbered and testable. Unresolved items go to Open questions.
8. STOP. Show a short spec summary (goal, key design points, acceptance criteria, open questions) and ask for explicit approval.
   - Changes requested -> edit `SPEC.md`, show the summary again, ask again.
   - Only on explicit approval -> set the first line to `Status: approved`.
9. Tracked mode only: after approval, `git add` exactly `<dir>/REQUEST.md` and `<dir>/SPEC.md` and commit them (`docs: spec for <slug>`, or the repo's convention). Untracked mode: never stage them.

Next: `/xwf plan <slug>` (or bare `/xwf`).
