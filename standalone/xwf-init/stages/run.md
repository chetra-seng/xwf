# xwf run

Usage: `xwf run [--auto] [--parallel] [slug]`. Goal: execute the tasks in `TASKS.md` through subagents, reviewing each one.

## Preconditions

Run `bash scripts/resolve.sh <slug>`. Every command below runs inside `worktree`.

1. `<dir>/TASKS.md` exists. Otherwise refuse and name `xwf plan <slug>`.
2. `<dir>/PROGRESS.md` exists. Missing -> recreate it from `TASKS.md` (every row `todo`, counts 0, Model from Level); warn that tasks already committed would rerun; ask first unless `--auto`.
3. `worktree_exists=yes` and `git -C <worktree> branch --show-current` is `feature_branch`. Otherwise refuse and name `xwf` (status shows how to restore the worktree).
4. Clean tree: `git status --porcelain` lists nothing except tracker files in `dir` and Files of rows `in-progress`/`review` (handled by resume). Otherwise refuse, list the files, tell the user to commit, stash or discard them.

## Steps

1. Resume from `PROGRESS.md`:
   - `in-progress` with no live subagent -> `todo` (keep counts). Check its Files for uncommitted changes (under `--parallel`: in its task worktree, if it still exists). Any -> show them and ask keep or discard; `--auto`: keep.
     - Keep -> Note `kept uncommitted changes: <files>`; the next brief's Prior findings says those files hold partial work from an interrupted attempt.
     - Discard -> `git restore --source=HEAD --staged --worktree -- <tracked files>`; delete the untracked ones.
   - `review` -> review its working changes (step 5).
   - `done` stays done. `blocked`: without `--auto`, show the blocker and ask before continuing.
2. Bootstrap: before the first Verify in this worktree, prepare it per `reference/worktrees.md` (install/bootstrap command; ask unless `--auto`; ask before copying ignored local config).
3. Pick work. Default (sequential): the first `todo` task whose dependencies are all `done`. `--parallel`: see below.
4. Launch:
   - Select model from Level and launcher via `reference/difficulty.md`.
   - Set `in-progress` and Model in `PROGRESS.md`.
   - Launch one subagent with the brief below; Working directory = the feature worktree (`--parallel`: the task worktree).
5. Review only after the subagent has exited. Set `review`.
   - Subagent reported `TASK PROBLEM: ...` -> check it; confirmed -> `task` failure (step 7).
   - Check every acceptance criterion against the diff of the task's Files.
   - No file outside Files changed. Exception: a lockfile the package manager produced when its manifest is in Files (`reference/files.md`); it belongs to the task.
   - Run the Verify command yourself, in the feature worktree (`--parallel`: in the task worktree).
6. Pass (sequential; `--parallel` integrates instead, see below):
   - Set `done`.
   - Commit: stage the task's Files by explicit path (plus its lockfile; plus `<dir>/TASKS.md` `<dir>/PROGRESS.md` in tracked mode); repo's commit convention; one commit per task. Only the orchestrator commits, one at a time.
   - Note `commit <sha>`.
7. Fail: classify it.
   - `agent` (implementation wrong or incomplete): Level attempts +1, Total attempts +1; findings in Note prefixed `<LEVEL> #<n>:` (e.g. `MID #2: ...`).
     - Level attempts < 2 -> findings to the same subagent (with the new Working directory if its task worktree was replaced); `in-progress`; back to step 5 when it exits.
     - Level attempts = 2 -> escalate LOW -> MID -> HIGH: new subagent, new model, fresh brief with all prior findings. Update Model; Level attempts 0.
     - 2 failures at HIGH -> `blocked`, reason in Note.
   - `task` (the task itself is wrong: Verify broken, wrong target or failing for reasons outside Files; a criterion contradicts the code, the spec or another criterion; needs a file not in Files (lockfile exception above); missing dependency on another task): `blocked` immediately, no attempt counted, no escalation. Note `task: <problem> -> <proposed TASKS.md row fix>`.
8. On `blocked`:
   - Without `--auto`: let running tasks finish and be reviewed, start nothing new, stop and ask (task, reason, findings). `task` failure approved -> edit the row in `TASKS.md`, set `todo`, Level attempts 0, continue.
   - With `--auto`: keep it `blocked`; every task depending on it (directly or transitively) -> `blocked`, Note `skipped (blocked by <ID>)`; continue independent tasks. Do not ask.
9. Repeat from step 3 until no `todo` task can start.
10. Update `PROGRESS.md` on every status change. Only the orchestrator writes `PROGRESS.md`, `TASKS.md`, `SPEC.md`.
11. Final report: done tasks with shas, blocked tasks with reasons, skipped tasks, kept uncommitted changes, Verify commands run and results.

## --parallel

Up to 4 tasks at once, each in its own task worktree. Use when tasks are independent and the build tolerates several trees.

1. Pick every `todo` task whose dependencies are all `done` and whose Files overlap no running task; cap 4.
2. Per task: `git -C <worktree> worktree add -b xwf-task/<slug>/<ID> <worktree>-<ID> <feature_branch>`; bootstrap it per `reference/worktrees.md`; launch the subagent there.
3. Review each task in its task worktree when its subagent exits (step 5, Verify in the task worktree). `agent`/`task` failures as in step 7.
4. Integrate passed tasks one at a time:
   1. In the task worktree commit the task's Files (plus lockfile) by explicit path, repo convention.
   2. In the feature worktree: `git cherry-pick <sha>`.
      - Conflict -> `git cherry-pick --abort`; task -> `todo`, Note `integration conflict; rerun on current feature branch`; no attempt counted; remove task worktree and branch.
   3. Rerun the task's Verify in the feature worktree.
      - Fail -> `git reset --keep HEAD~1`; `agent` failure with findings `passes alone, fails on the feature branch: ...`; the retry starts from a new task worktree on the current tip.
   4. Pass -> `done`. Tracked mode: stage `<dir>/TASKS.md` `<dir>/PROGRESS.md`, `git commit --amend --no-edit` (local, unpublished). Note `commit <sha>`.
   5. Remove the task worktree (`git worktree remove <worktree>-<ID>`) and `git branch -D xwf-task/<slug>/<ID>`.
5. Start new tasks as slots free. Never `--force`/`-D` anything but `xwf-task/<slug>/*` without asking.

## Subagent brief

Fill every section; paste content, do not reference tracker paths.

```
## Goal
<ID>: <Title>
<one or two sentences from the task row>

## Working directory
<absolute path of the feature worktree or task worktree>
Run every command there.

## Spec excerpt
<only the relevant SPEC.md sections, pasted verbatim>

## Allowed files
- <path>
- <path>
Edit or create only these files. When you change a dependency manifest, let the package manager update its lockfile; never hand-edit a lockfile.

## Acceptance criteria
1. <criterion>
2. <criterion>

## Verify command
<narrowest command from the task row>
Run it and make it pass.

## Rules
- Follow the existing code conventions; do not create new conventions.
- Do not touch REQUEST.md, SPEC.md, TASKS.md, PROGRESS.md, or anything under .workflow/.
- No state-changing git commands: no commit, stage, checkout, stash, reset.
- If the task itself is wrong (Verify broken, criteria contradict the code or each other, a needed file is not allowed, a missing prerequisite), stop and report `TASK PROBLEM: <what and why>`; do not work around it.
- When done, report: the list of changed files, and the full output of the verify command.

## Prior findings
<only on retry or escalation: findings from previous attempts; otherwise omit>
```

Next: `xwf finish <slug>` when all rows are `done`; otherwise resolve blockers and run `xwf run <slug>` again.
