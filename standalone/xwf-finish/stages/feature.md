# xwf feature

Goal: turn a request into an approved `SPEC.md`. Creates no branch and no worktree: the trackers stay in the main checkout until `xwf run` starts the feature (CORE.md, "Where a feature lives").

## Steps

1. Get the requests, in this order:
   - the arguments the user passed (after `feature`): each double-quoted string is one request; each path to an existing file (such as a `REQUEST.md`) is one request -> read it; the remaining text, if any, is one request as a whole. Never split unquoted text yourself;
   - otherwise ask the user for the request.

   Several requests -> before writing anything, list them numbered, each with a proposed slug and branch (step 2 rules, all slugs different), and confirm the list, slugs and prefix in one question (one prefix for all unless the user sets one per request; risks as in step 2). Then run steps 3-10 for each request in turn, finishing one feature (approved `SPEC.md`) before starting the next: each gets its own slug, `REQUEST.md`, `SPEC.md` and approval. The confirmed slug replaces the step 2 proposal; a slug refused in step 5 -> ask for another one for that request only.
2. Propose a slug and its branch:
   - Slug: kebab-case, at most 4 words, matching `^[a-z0-9][a-z0-9-]*$`.
   - Branch: `<prefix><slug>`, suggesting `branch_prefix` from `bash scripts/resolve.sh` (the `branchPrefix` setting, default `xwf/`). The user may pick another prefix for this feature, such as `feat/` or `fix/` (rules in `reference/worktrees.md`, "Branch prefix"). A prefix other than `xwf/` that is not `branch_prefix` -> tell the user its risks from that section once, then use the prefix they settle on. `xwf run` creates the branch later.
   Do not write anything yet; confirm the slug and branch together with the first interview round (step 5).
3. Before asking anything, read the code relevant to the request (entry points, affected modules, existing patterns, tests).
4. Ask ONLY what the code cannot answer: scope, edge cases, tradeoffs, interface/API shape, data/migration changes, permissions. Batch questions, at most 5 per round, and give a recommended default for each.
5. First round includes the slug and branch proposal. After the user replies, run `bash scripts/resolve.sh <slug>` and check, in order:
   - `feature_branch_exists=yes` or `dir` exists -> refuse: the slug is taken; name `feature_branch` if set (slugs are unique across prefixes and bases). Offer to resume it (`xwf`) or choose another slug.
   - `git -C <main_root> show-ref --verify refs/heads/<prefix><slug>` succeeds -> refuse: a branch xwf did not create has that name, and xwf never adopts one. Ask for another slug or prefix.
6. Create `dir` (`<main_root>/.workflow/<slug>`) and write `<dir>/REQUEST.md` with the user's request verbatim. No rewording, no summary.
7. Repeat question rounds until scope, edge cases, and acceptance are clear. Do not ask what the code answers.
8. Fill `templates/SPEC.md` into `<dir>/SPEC.md` with first line `Status: draft` and second line `Branch: <prefix><slug>`. Acceptance criteria numbered and testable. Unresolved items go to Open questions.
9. STOP. Show a short spec summary (goal, key design points, acceptance criteria, open questions) and ask for explicit approval.
   - Changes requested -> edit `SPEC.md`, show the summary again, ask again.
   - Only on explicit approval -> set the first line to `Status: approved`.
10. Commit nothing, in any mode: the trackers stay uncommitted in the main checkout. `xwf run` moves them into the feature worktree and, in tracked mode, commits them there.

Next: `xwf plan <slug>` (or bare `xwf`); several features -> one `xwf plan <slug>` per slug.
