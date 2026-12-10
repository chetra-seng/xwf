# xwf run

Usage: `xwf run [--auto] [--parallel] [--finish] [slug...]`. Goal: give each feature its branch and worktree on its first run, then execute the tasks in `TASKS.md` through subagents, reviewing each one.

- `--auto`: run unattended; a blocked task does not stop independent ones (step 8).
- `--parallel`: run independent tasks at once, each in its own task worktree ("--parallel" below).
- `--finish`: once every row is `done`, continue with `stages/finish.md` (step 12). `auto_pr=true` implies it.

## Pick features

1. Slugs given -> those, in the given order.
2. No slug, and `branch` has a base record (`git config branch.<branch>.xwfBase` prints a value; you are inside a feature worktree) -> that feature.
3. No slug otherwise -> list every feature in stage `run` or `blocked` (CORE.md, "Stage detection"), one line each: slug, stage, and `worktree` or `not started`. Ask whether to run all of them; the user may pick some instead. Ask even when only one is listed, also under `--auto`. None listed -> say so, name `xwf plan <slug>` for features in stage `plan` (or `xwf feature <request>`), and stop.
4. Per feature, run `bash scripts/resolve.sh <slug>` and detect its stage. Only `run` and `blocked` go on. Any other stage -> skip that feature and name the command its stage needs (e.g. `xwf plan <slug>`, `xwf finish <slug>`); continue with the rest.

## Start

For every picked feature, before any of them is dispatched, so all questions come first:

- `worktree_exists=yes` -> nothing to start.
- `feature_branch_exists=yes`, `worktree_exists=no` -> ask, then `git -C <main_root> worktree add <worktree> <feature_branch>`. Declined -> skip the feature.
- `feature_branch_exists=no` (first run):
  1. Branch: the `Branch:` line of `<dir>/SPEC.md`; none -> `<branch_prefix><slug>`. `git -C <main_root> show-ref --verify refs/heads/<branch>` succeeds, or the `worktree` path exists -> skip the feature: xwf never adopts an existing branch or directory. Tell the user to remove it, or to choose another prefix by editing the `Branch:` line (risks in `reference/worktrees.md`, "Branch prefix").
  2. Base: `base_branch` if set, else `branch` (the branch of the checkout you run in).
     - `base_branch` set but no local branch has that name (`git show-ref --verify refs/heads/<base_branch>` fails) -> stop: the `baseBranch` setting is `<base_branch>` and this repo has no such branch (`bash scripts/settings.sh show` names the file it comes from); fix with `xwf config baseBranch <branch>` or `xwf config baseBranch --unset`.
     - Base empty (detached HEAD), a feature branch (`git config branch.<base>.xwfBase` prints a value), or starting with `xwf/` or `xwf-task/` (inside another feature) -> ask which branch to start from, once for all picked features; suggest `default_branch`.
     - Tell the user once: the feature starts from `<base>` and `xwf finish` merges it back into `<base>`.
  3. Refresh the base branch (`reference/worktrees.md`, "Refresh the base branch").
  4. `git -C <main_root> worktree add -b <branch> <worktree> <base>`, then record the base right away: `git -C <main_root> config branch.<branch>.xwfBase <base>`. Without the record xwf does not recognise the branch as a feature.
  5. Move the trackers into the worktree; never copy them, so one place holds them. `workflow` layout: `mkdir -p <worktree>/.workflow`, then `mv <dir> <worktree>/.workflow/<slug>`. `root` layout: move the files in `<dir>` to `<worktree>/`, then remove the empty `<dir>`.
  6. Re-run `bash scripts/resolve.sh <slug>` inside `worktree`; `dir` now points into it.
  7. Tracked mode: in `worktree`, `git add` exactly `<dir>/REQUEST.md`, `<dir>/SPEC.md`, `<dir>/TASKS.md` and `<dir>/PROGRESS.md`, and commit them (`docs: spec and plan for <slug>`, or the repo's convention).
  8. Run the "Shared resources" check in `reference/worktrees.md` and warn once.

## Dispatch

- This session runs inside the feature's worktree (`root` = `worktree`) -> run it here: "Preconditions", then "Steps".
- `tuios=auto` and `command -v tuios` succeeds -> start one tuios session per feature ("tuios session" below). Do not run those features here.
- Otherwise -> run the features here, one after the other in the picked order, each inside its own `worktree` ("Preconditions", then "Steps"); tell the user how to give this session access to each worktree (`reference/worktrees.md`, "Layout & naming"). A feature left with `blocked` rows does not stop the next one. End with one combined final report.

### tuios session

1. Session name: the basename of `worktree` (e.g. `myapp-xwf-dark-mode`).
2. Agent: the CLI of the harness you run in, as the user starts it: `claude` (Claude Code), `omp`, or `codex`. Any other harness -> tell the user tuios sessions support these three, and run the features here instead.
3. Prompt: this harness's command form of `xwf run <flags> <slug>`, passing on `--auto`, `--parallel` and `--finish` as given (e.g. `/xwf:run --auto dark-mode`, `/skill:xwf-run dark-mode`, `$xwf-run dark-mode`).
4. `tuios list-agents -s <session> --json` lists an agent in state `working` or `needs_input` -> the feature already runs there; tell the user and start nothing.
5. `tuios start-agent '<agent>' -s <session> --cwd <worktree> --name xwf-<slug> --prompt '<prompt>'`. It creates the session when missing and returns once the prompt is typed. Non-zero exit -> show its output (e.g. the agent waits on a folder-trust question; tuios keeps the pane for the user). Never run that feature here as well.
6. Report one line per feature: slug, worktree, session, and how to open it (`tuios attach <session>`, or switch to it inside tuios). Each session runs its own feature, asks its own questions and gives its own final report. Stop.

## Preconditions

For one feature, after "Start". Every command below runs inside `worktree`.

1. `<dir>/TASKS.md` exists. Otherwise refuse and name `xwf plan <slug>`.
2. `<dir>/PROGRESS.md` exists. Missing -> recreate it from `TASKS.md` (every row `todo`, counts 0, Model from Level); warn that tasks already committed would rerun; ask first unless `--auto`.
3. `worktree_exists=yes` and `git -C <worktree> branch --show-current` is `feature_branch`. Otherwise refuse and name `xwf` (status shows how to restore the worktree).
4. Clean tree: `git status --porcelain` lists nothing except tracker files in `dir` and Files of rows `in-progress`/`review` (handled by resume). Otherwise refuse, list the files, tell the user to commit, stash or discard them.

## Steps

1. Resume from `PROGRESS.md`:
   - `in-progress` with no live subagent -> resume in the original working directory (`--parallel`: verify the task worktree as in parallel step 2 before touching any files). Check its Files for uncommitted changes. Any -> show them and ask keep or discard; `--auto`: keep. Return the task to `todo` without changing its level or attempt counts.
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
   - If the launcher stops without starting an agent, record the launch error in Note, keep the row `in-progress` for resume, and preserve its worktree and attempt counts. Start no new tasks; finish reviewing any already running.
5. Review only after the subagent has exited. Set `review`.
   - Subagent reported `TASK PROBLEM: ...` -> check it; confirmed -> `task` failure (step 7).
   - Check every acceptance criterion against the diff of the task's Files.
   - No file outside Files changed. Exception: a lockfile the package manager produced when its manifest is in Files (`reference/files.md`); it belongs to the task.
   - Run the Verify command yourself, in the feature worktree (`--parallel`: in the task worktree), and judge its output per `reference/difficulty.md`, "Output checks".
6. Pass (sequential; `--parallel` integrates instead, see below):
   - Set `done`.
   - Commit: stage the task's Files by explicit path (plus its lockfile; plus `<dir>/TASKS.md` `<dir>/PROGRESS.md` in tracked mode); repo's commit convention; one commit per task. Only the orchestrator commits, one at a time.
   - Note `commit <sha>`.
7. Fail: classify it.
   - `agent` (implementation wrong or incomplete): Level attempts +1, Total attempts +1; findings in Note prefixed `<LEVEL> #<n>:` (e.g. `MID #2: ...`).
     - Level attempts < 2 -> findings to the same subagent (with the new Working directory if its task worktree was replaced); `in-progress`; back to step 5 when it exits.
     - Level attempts = 2 -> escalate CHORE -> LOW -> MID -> HIGH: new subagent, new model, fresh brief with all prior findings. Update Model; Level attempts 0.
     - 2 failures at HIGH -> `blocked`, reason in Note.
   - `task` (the task itself is wrong: Verify broken, wrong target or failing for reasons outside Files; a criterion contradicts the code, the spec or another criterion; needs a file not in Files (lockfile exception above); missing dependency on another task): `blocked` immediately, no attempt counted, no escalation. Note `task: <problem> -> <proposed TASKS.md row fix>`.
8. On `blocked`:
   - Without `--auto`: let running tasks finish and be reviewed, start nothing new, stop and ask (task, reason, findings). `task` failure approved -> edit the row in `TASKS.md`, set `todo`, Level attempts 0, continue.
   - With `--auto`: keep it `blocked`; every task depending on it (directly or transitively) -> `blocked`, Note `skipped (blocked by <ID>)`; continue independent tasks. Do not ask.
9. Repeat from step 3 until no `todo` task can start.
10. Update `PROGRESS.md` on every status change. Only the orchestrator writes `PROGRESS.md`, `TASKS.md`, `SPEC.md`.
11. Final report: done tasks with shas, blocked tasks with reasons, skipped tasks, kept uncommitted changes, Verify commands run and results.
12. Every row `done` and (`--finish` or `auto_pr=true`) -> read `stages/finish.md` and follow it for this slug. Finish still asks before a local merge, also under `--auto`; with `auto_pr=true` it opens a pull request without asking.

## --parallel

Up to 4 tasks at once, each in its own task worktree. Use when tasks are independent and the build tolerates several trees.

1. Pick every `todo` task whose dependencies are all `done` and whose Files overlap no running task; cap 4.
2. For each task, use branch `xwf-task/<slug>/<ID>` at `<worktree>-<ID>`. Check `git -C <worktree> worktree list --porcelain`:
   - Neither path nor branch exists -> `git -C <worktree> worktree add -b xwf-task/<slug>/<ID> <worktree>-<ID> <feature_branch>`.
   - The expected path is registered on the expected branch and `git -C <worktree>-<ID> branch --show-current` confirms it -> reuse it as-is, including partial edits. Do not run `worktree add` again.
   - Any other combination (including a missing checkout, occupied path, or branch checked out elsewhere) -> stop and report the mismatch. Never reset, delete, or adopt a different checkout to resume.
   - Bootstrap per `reference/worktrees.md`; launch the subagent in that task worktree.
3. Review each task in its task worktree when its subagent exits (step 5, Verify in the task worktree). `agent`/`task` failures as in step 7.
4. Integrate passed tasks one at a time:
   1. In the task worktree commit the task's Files (plus lockfile) by explicit path, repo convention.
   2. In the feature worktree: `git cherry-pick <sha>`.
      - Conflict -> `git cherry-pick --abort`; task -> `todo`, Note `integration conflict; rerun on current feature branch`; no attempt counted; remove task worktree and branch.
   3. Rerun the task's Verify in the feature worktree ("Output checks" as in step 5).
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
- When done, report: the list of changed files, and the verify command's exit code; on failure, its failing lines verbatim (at most 40 lines), never the full output.

## Prior findings
<only on retry or escalation: findings from previous attempts; otherwise omit>
```

Next: `xwf finish <slug>` when all rows are `done` (`--finish` or `autoPr` continue into it); otherwise resolve blockers and run `xwf run <slug>` again.
