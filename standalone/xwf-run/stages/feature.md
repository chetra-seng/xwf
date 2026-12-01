# xwf feature

Goal: create the feature branch and worktree, and turn a request into an approved `SPEC.md`.

## Steps

1. Get the requests, in this order:
   - the arguments the user passed (after `feature`): each double-quoted string is one request; each path to an existing file (such as a `REQUEST.md`) is one request -> read it; the remaining text, if any, is one request as a whole. Never split unquoted text yourself;
   - otherwise ask the user for the request.

   Several requests -> before creating anything, list them numbered, each with a proposed slug and branch (step 2 rules, all slugs different), and confirm the list, slugs and prefix in one question (one prefix for all unless the user sets one per request; risks as in step 2). Then run steps 3-11 for each request in turn, finishing one feature (approved `SPEC.md`) before starting the next: each gets its own slug, branch, worktree, `REQUEST.md`, `SPEC.md` and approval. The confirmed slug replaces the step 2 proposal; a slug refused in step 5 -> ask for another one for that request only.
2. Propose a slug and its branch:
   - Slug: kebab-case, at most 4 words, matching `^[a-z0-9][a-z0-9-]*$`.
   - Branch: `<prefix><slug>`, suggesting `branch_prefix` from `bash scripts/resolve.sh` (the `branchPrefix` setting, default `xwf/`). The user may pick another prefix for this feature, such as `feat/` or `fix/` (rules in `reference/worktrees.md`, "Branch prefix"). A prefix other than `xwf/` that is not `branch_prefix` -> tell the user its risks from that section once, then use the prefix they settle on.
   Do not create anything yet; confirm the slug and branch together with the first interview round (step 5).
3. Before asking anything, read the code relevant to the request (entry points, affected modules, existing patterns, tests).
4. Ask ONLY what the code cannot answer: scope, edge cases, tradeoffs, interface/API shape, data/migration changes, permissions. Batch questions, at most 5 per round, and give a recommended default for each.
5. First round includes the slug and branch proposal. After the user replies, run `bash scripts/resolve.sh <slug>` and check, in order:
   - `feature_branch_exists=yes` with `worktree_exists=no` -> refuse to create; offer to resume: ask, then `git -C <main_root> worktree add <worktree> <feature_branch>` and continue with the stage `xwf` reports for it.
   - `worktree_exists=yes`, the `worktree` path exists, or `dir` exists -> refuse; name `feature_branch` if set (slugs are unique across prefixes and bases); offer to resume it (`xwf`) or choose another slug.
   - `git -C <main_root> show-ref --verify refs/heads/<prefix><slug>` succeeds -> refuse: a branch xwf did not create has that name, and xwf never adopts one. Ask for another slug or prefix.
6. Pick the base branch and create the branch and worktree:
   1. Base: `base_branch` if set, else `branch` (the branch the user is on).
      - `base_branch` set but no local branch has that name (`git show-ref --verify refs/heads/<base_branch>` fails) -> stop: the `baseBranch` setting is `<base_branch>` and this repo has no such branch (`bash scripts/settings.sh show` names the file it comes from); fix with `xwf config baseBranch <branch>` or `xwf config baseBranch --unset`.
      - Base empty (detached HEAD), a feature branch (`git config branch.<base>.xwfBase` prints a value), or starting with `xwf/` or `xwf-task/` (inside another feature) -> ask which branch to start from; suggest `default_branch`.
      - Tell the user once: the feature starts from `<base>` and `xwf finish` merges it back into `<base>`.
   2. Refresh the base branch (`reference/worktrees.md`, "Refresh the base branch").
   3. `git -C <main_root> worktree add -b <prefix><slug> <worktree> <base>`, then record the base right away: `git -C <main_root> config branch.<prefix><slug>.xwfBase <base>`. Without the record xwf does not recognise the branch as a feature.
   4. Re-run `bash scripts/resolve.sh <slug>` inside `worktree`. From here on every git command, script and subagent runs inside `worktree`.
   5. Run the checks in `reference/worktrees.md` ("Shared resources", "Fresh worktree") and warn once.
   6. Tell the user the worktree path; Claude Code: `/add-dir <worktree>` (or start Claude Code inside it) so edits there don't prompt.
7. Create `dir` and write `<dir>/REQUEST.md` with the user's request verbatim. No rewording, no summary.
8. Repeat question rounds until scope, edge cases, and acceptance are clear. Do not ask what the code answers.
9. Fill `templates/SPEC.md` into `<dir>/SPEC.md` with first line `Status: draft`. Acceptance criteria numbered and testable. Unresolved items go to Open questions.
10. STOP. Show a short spec summary (goal, key design points, acceptance criteria, open questions) and ask for explicit approval.
    - Changes requested -> edit `SPEC.md`, show the summary again, ask again.
    - Only on explicit approval -> set the first line to `Status: approved`.
11. Tracked mode only: after approval, in `worktree` on `feature_branch`, `git add` exactly `<dir>/REQUEST.md` and `<dir>/SPEC.md` and commit them (`docs: spec for <slug>`, or the repo's convention). Untracked mode: never stage them.

Next: `xwf plan <slug>` (or bare `xwf`); several features -> one `xwf plan <slug>` per slug.
