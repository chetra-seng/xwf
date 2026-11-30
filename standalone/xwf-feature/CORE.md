# xwf core

Spec-first feature workflow: interview -> SPEC.md (user approval) -> TASKS.md -> subagent execution with per-task review -> finish. Each feature lives on its own branch `xwf/<slug>` in its own git worktree, so several features can be open at once.

The wrapper skill that sent you here defined three things. Use them throughout:

- **xwf home**: the directory every xwf path is relative to (`CORE.md`, `stages/`, `reference/`, `templates/`, `scripts/`).
- **Command form**: how the user types commands. xwf files write commands as `xwf <command> <args>`, e.g. `xwf run <slug>`. Show them to the user in the wrapper's form: `/xwf-run <slug>` (skill installs) or `/xwf:run <slug>` (Claude Code plugin). Bare `xwf` is `/xwf` (skill installs) or `/xwf:xwf` (plugin).
- **Arguments**: what the user passed.

## 1. Resolve trackers

`xwf setup` and `xwf config` are the exceptions: they need no trackers, slug or stage. Skip sections 1-4 and follow only `stages/setup.md` or `stages/config.md`.

Per feature the tracker files are `REQUEST.md`, `SPEC.md`, `TASKS.md`, `PROGRESS.md`.

Run `bash <xwf home>/scripts/resolve.sh [slug]` from inside the target repo: the main checkout or any of its worktrees. Pass the slug when known. It prints `key=value` lines:

- `root`: toplevel of the checkout it ran in.
- `main_root`: toplevel of the main checkout.
- `default_branch`: the branch features start from and merge into; empty if unknown.
- `branch`: current branch; empty when detached.
- `layout`: `workflow` (trackers in `.workflow/<slug>/` inside the feature worktree) or `root` (trackers at the feature worktree root; chosen when ignore rules ignore a root-level `REQUEST.md`).
- `mode`: `unset`, `untracked`, or `tracked`.
- `ignore_source`: `<file>:<line>:<pattern>` of the ignore rule that makes trackers untracked; empty otherwise.
- `features`: comma-separated slugs: branches `xwf/<slug>` plus `.workflow/<slug>/` directories in `root`; empty if none.
- `launcher`: subagent launcher preference from `git config xwf.launcher`: `auto` (default), `omp`, or `headless`. Use it in `reference/difficulty.md`.
- `low_model`, `mid_model`, `high_model`: model per difficulty level from `git config xwf.lowModel` / `xwf.midModel` / `xwf.highModel`; defaults `haiku`, `sonnet`, `opus`.
- `setup`: `yes` once `xwf setup` has run (`git config xwf.setupVersion` is set), else `no`.
- `dir`: tracker directory. Without a slug: `<root>/.workflow` (or `root`). With a slug: inside the feature worktree when it exists; else `<root>/.workflow/<slug>` when that exists (a merged feature); else where `xwf feature` will create it.

With a slug it also prints:

- `feature_branch`: `xwf/<slug>`; `feature_branch_exists`: `yes` or `no`.
- `worktree`: the worktree that has `feature_branch` checked out; if none, the path `xwf feature` will create (`<parent of main_root>/<repo>-xwf-<slug>`, or under `git config xwf.worktreeRoot`).
- `worktree_exists`: `yes` or `no`.

Act on `setup` first: `no` -> stop before anything else. Tell the user xwf is not set up yet and to run `xwf setup` (in the wrapper's command form): it asks for each setting one at a time and suggests the defaults. Do not continue.

Then act on `mode`:

- `unset` -> read `stages/init.md` and follow it first, then continue with the dispatched stage.
- `untracked` -> NEVER stage or commit tracker files.
- `tracked` -> commit tracker updates together with the task they belong to.

Any `error=` line -> stop and report the error to the user. Do not continue. `error=invalid-launcher`: `xwf.launcher` must be `auto`, `omp` or `headless`; tell the user to fix it with `xwf config launcher <value>` or `xwf setup`.

Git ignore rules are the only source of truth for mode. Do not create a config file.

## 2. Work inside the feature worktree

- Once a slug is chosen and `worktree_exists=yes`, run every git command, script, subagent, and Verify command for that feature inside `worktree` (`cd` there, or `git -C <worktree>`). Never edit a feature's files from another checkout.
- Tracker paths are `dir` from a resolve run with the slug.
- Worktree naming, bootstrap, shared resources, refreshing the default branch, and the merge lock: `reference/worktrees.md`.

## 3. Slug selection

Open feature = a slug in `features` whose `SPEC.md` (in that slug's `dir`) is not `Status: finished`.

1. An explicit slug argument wins.
2. Else, if `branch` is `xwf/<slug>` (you are inside a feature worktree), use that slug.
3. Else, if exactly one open feature exists, use it.
4. Else, if several are open, list them and ask the user which one.
5. With the slug chosen, re-run `bash <xwf home>/scripts/resolve.sh <slug>` so `dir` and `worktree` point at that feature.

## 4. Stage detection

Detect from the resolve output and the tracker files in `dir`. Check rows top to bottom; the first match wins:

| State | Stage | Next |
|---|---|---|
| SPEC.md `Status: finished` | closed | none (not an open feature) |
| `feature_branch_exists=yes`, `worktree_exists=no` | worktree missing | ask, then `git -C <main_root> worktree add <worktree> <feature_branch>`; detect again |
| any PROGRESS.md row `blocked` | blocked | show blocker, ask the user |
| TASKS.md exists, PROGRESS.md missing | run | `xwf run <slug>` recreates PROGRESS.md from TASKS.md, all rows `todo` (asks first unless `--auto`) |
| PROGRESS.md has todo/in-progress/review rows | run | `xwf run <slug>` |
| PROGRESS.md rows all `done` | finish | `xwf finish <slug>` |
| SPEC.md `Status: approved`, no TASKS.md | plan | `xwf plan <slug>` |
| SPEC.md `Status: draft` (or only REQUEST.md) | spec | continue the interview / ask for approval in `worktree` (`stages/feature.md` steps 8-11) |
| none | — | ask for a request (`xwf feature <request>`) |

## 5. Global rules

- Each stage checks its precondition; if unmet, refuse and name the command to run instead.
- Read a stage file only when that stage starts.
- Subagents never see these files; every subagent brief must be self-contained (format in `stages/run.md`).
- Only the orchestrator writes PROGRESS.md, TASKS.md, and SPEC.md.
- Stage files by explicit path; never `git add -A` or `git add .`.
- Follow the repo's existing commit-message convention; never add co-author trailers.
- Never hand-edit generated files (changelogs, version manifests, lockfiles) unless the repo maintains them by hand. Lockfiles change only through the package manager (`reference/files.md`).
- Never push to a remote unless the user asks; never force-push; never merge into `default_branch` without the user's explicit yes.
