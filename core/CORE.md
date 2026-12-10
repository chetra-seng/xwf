# xwf core

Spec-first feature workflow: interview -> SPEC.md (user approval) -> TASKS.md -> subagent execution with per-task review -> finish. The spec and plan are written in the main checkout. The feature's first `xwf run` gives it its own branch `<prefix><slug>` (`xwf/<slug>` unless the user picks another prefix) in its own git worktree, so several features can run at once, each in its own tuios session when tuios is installed. Its `<base>`, the branch the feature started from and merges back into, is recorded in the repo's git config when the branch is created (`reference/worktrees.md`, "Layout & naming").

The wrapper skill that sent you here defined three things. Use them throughout:

- **xwf home**: the directory every xwf path is relative to (`CORE.md`, `stages/`, `reference/`, `templates/`, `scripts/`).
- **Command form**: how the user types commands. xwf files write commands as `xwf <command> <args>`, e.g. `xwf run <slug>`. Use the wrapper's form for this harness, including its form for bare `xwf`.
- **Arguments**: what the user passed.

## 1. Resolve trackers

`xwf setup` and `xwf config` are the exceptions: they need no trackers, slug or stage. Skip sections 1-4 and follow only `stages/setup.md` or `stages/config.md`.

Per feature the tracker files are `REQUEST.md`, `SPEC.md`, `TASKS.md`, `PROGRESS.md`.

Run `bash <xwf home>/scripts/resolve.sh [slug]` from inside the target repo: the main checkout or any of its worktrees. Pass the slug when known. It prints `key=value` lines:

- `root`: toplevel of the checkout it ran in.
- `main_root`: toplevel of the main checkout.
- `default_branch`: the repo's default branch (`origin/HEAD`, else `init.defaultBranch`, `main`, `master`, `trunk`); empty if unknown. Suggested when a new feature has no usable base.
- `base_branch`: the `baseBranch` setting, the branch new features start from and merge back into; empty means the branch the user is on (`stages/run.md`, "Start").
- `branch_prefix`: the `branchPrefix` setting, the prefix suggested for new feature branches; default `xwf/`.
- `branch`: current branch; empty when detached.
- `layout`: `workflow` (trackers in `.workflow/<slug>/` inside the feature worktree) or `root` (trackers at the feature worktree root; chosen when ignore rules ignore a root-level `REQUEST.md`). Either way, a feature not run yet keeps its trackers in `<main_root>/.workflow/<slug>/`.
- `mode`: `unset`, `untracked`, or `tracked`.
- `ignore_source`: `<file>:<line>:<pattern>` of the ignore rule that makes trackers untracked; empty otherwise.
- `features`: comma-separated slugs: feature branches (local branches with a base record, `branch.<name>.xwfBase` in the repo's git config; the slug is the last path component) plus `.workflow/<slug>/` directories in `root` and `main_root`; empty if none. Slugs are unique across prefixes and bases.
- `legacy_branches`: comma-separated branches under `xwf/` without a base record, made by an older xwf (`xwf/<base>/<slug>` or `xwf/<slug>`); empty if none.
- `launcher`: subagent launcher preference from the `launcher` setting: `auto` (default), `omp`, or `headless`. Use it in `reference/difficulty.md`.
- `chore_model`, `low_model`, `mid_model`, `high_model`: model per difficulty level from the `choreModel` / `lowModel` / `midModel` / `highModel` settings; defaults `haiku`, `haiku`, `sonnet`, `opus`. A setting may end in `:<effort>` (`minimal`, `low`, `medium`, `high`, `xhigh`, `max`), which is split off into `chore_effort`, `low_effort`, `mid_effort`, `high_effort`; empty means no effort is passed (`reference/difficulty.md`).
- `tuios`: the `tuios` setting: `auto` (default; `xwf run` starts each feature in its own tuios session when `tuios` is installed) or `off` (`stages/run.md`, "Dispatch").
- `auto_pr`: the `autoPr` setting, `true` or `false` (default). `true`: `xwf finish` pushes the feature branch and opens a pull request with `gh` instead of merging locally, without asking, and `xwf run` continues into finish once every task is `done` (`stages/finish.md`, "Pull request").
- `setup`: `yes` once `xwf setup` has run (`setupVersion` is set in the user settings file), else `no`.
- `project_ignored`: `worktreeRoot` when the committed project settings file sets it (ignored there); empty otherwise.
- `dir`: tracker directory. Without a slug: `<root>/.workflow` (or `root`). With a slug: inside the feature worktree when it exists; else `<main_root>/.workflow/<slug>` when that exists (a feature not run yet, or a kept copy of a finished one); else `<root>/.workflow/<slug>` when that exists (a merged feature); else `<main_root>/.workflow/<slug>`, where `xwf feature` creates it.

With a slug it also prints:

- `feature_branch`: the feature branch whose last path component is the slug, else empty; `feature_base`: its recorded base, else empty; `feature_branch_exists`: `yes` or `no`.
- `worktree`: the worktree that has `feature_branch` checked out; if none, the path `xwf run` will create (`<parent of main_root>/<repo>-xwf-<slug>`, or under the `worktreeRoot` setting).
- `worktree_exists`: `yes` or `no`.

Settings live in three JSON files, highest precedence first: local `<main_root>/.xwf/settings.local.json` (you, this repo; hidden from git), project `<main_root>/.xwf/settings.json` (committed, the whole team), user `~/.xwf/settings.json` (you, every repo). Read and write them only through `bash <xwf home>/scripts/settings.sh` (`stages/config.md`); never edit them by hand.

Act on `setup` first: `no` -> stop before anything else. Tell the user xwf is not set up yet and to run `xwf setup` (in the wrapper's command form): it asks for each setting one at a time and suggests the defaults. Do not continue.

`project_ignored` non-empty -> tell the user once that `worktreeRoot` in `.xwf/settings.json` is ignored because it is a path on each person's machine; offer to move it with `xwf config worktreeRoot <dir> --local` (or `--user`) and remove it from the project file. Then continue.

Then act on `legacy_branches`: non-empty -> stop. These branches come from an older xwf that kept the base in the branch name (`xwf/<base>/<slug>`) or nowhere (`xwf/<slug>`). Show one command per branch that records its base and keeps its name: `git -C <main_root> config branch.<branch>.xwfBase <base>`, with `<base>` the part between `xwf/` and the last `/`, or `<default_branch>` for `xwf/<slug>` unless the user knows it started elsewhere. Ask, run them on yes, then continue. Declined -> do not continue.

Then act on `mode`:

- `unset` -> read `stages/init.md` and follow it first, then continue with the dispatched stage.
- `untracked` -> NEVER stage or commit tracker files.
- `tracked` -> commit tracker updates together with the task they belong to.

Any `error=` line -> stop and report the error to the user. Do not continue.

- `error=jq-missing`: xwf reads its settings with `jq`; tell the user to install it (e.g. `brew install jq`, `apt install jq`).
- `error=invalid-settings` (with `settings_file=<path>`): that file is not a JSON object; show the path and ask the user to fix or delete it.
- `error=invalid-launcher`: `launcher` must be `auto`, `omp` or `headless`; tell the user to fix it with `xwf config launcher <value>` or `xwf setup`.
- `error=invalid-tuios`: `tuios` must be `auto` or `off`; tell the user to fix it with `xwf config tuios <value>`.
- `error=invalid-auto-pr`: `autoPr` must be `true` or `false`; tell the user to fix it with `xwf config autoPr <value>`.
- `error=ambiguous-slug` (with `branches=<branch>,<branch>`): two feature branches share the slug; list them and ask the user to rename one (`git branch -m`; its base record moves along) or delete one.
- `error=invalid-branch-prefix`: the `branchPrefix` setting must end with `/`, form a valid branch name, and not start with `xwf-task/`; tell the user to fix it with `xwf config branchPrefix <prefix>` or `xwf config branchPrefix --unset`.

Git ignore rules are the only source of truth for mode. Do not record mode in the settings files.

## 2. Where a feature lives

- Before its first `xwf run`, a feature has no branch and no worktree. Its trackers sit uncommitted in `dir` (`<main_root>/.workflow/<slug>/`); `xwf feature` and `xwf plan` edit only those files there and never create a branch or worktree. `xwf run` creates both and moves the trackers into the worktree (`stages/run.md`, "Start").
- Once a slug is chosen and `worktree_exists=yes`, run every git command, script, subagent, and Verify command for that feature inside `worktree` (`cd` there, or `git -C <worktree>`). Never edit a feature's files from another checkout.
- Tracker paths are `dir` from a resolve run with the slug.
- Worktree naming, bootstrap, shared resources, refreshing the base branch, and the merge lock: `reference/worktrees.md`.

## 3. Slug selection

Open feature = a slug in `features` whose stage (section 4) is not `closed`. `xwf run` picks its features itself (`stages/run.md`, "Pick features").

1. An explicit slug argument wins.
2. Else, if `branch` has a base record (`git config branch.<branch>.xwfBase` prints a value; you are inside a feature worktree), use its last path component as the slug.
3. Else, if exactly one open feature exists, use it.
4. Else, if several are open, list them and ask the user which one.
5. With the slug chosen, re-run `bash <xwf home>/scripts/resolve.sh <slug>` so `dir` and `worktree` point at that feature.

## 4. Stage detection

Detect from the resolve output and the tracker files in `dir`. Check rows top to bottom; the first match wins:

| State | Stage | Next |
|---|---|---|
| SPEC.md `Status: finished`, `feature_branch_exists=no` | closed | none (not an open feature) |
| SPEC.md `Status: finished`, `feature_branch_exists=yes` | pr | `xwf finish <slug>`: checks the pull request; once it is merged, offers to remove the worktree and branch |
| `feature_branch_exists=yes`, `worktree_exists=no` | worktree missing | ask, then `git -C <main_root> worktree add <worktree> <feature_branch>`; detect again |
| any PROGRESS.md row `blocked` | blocked | show blocker, ask the user |
| TASKS.md exists, PROGRESS.md missing | run | `xwf run <slug>` recreates PROGRESS.md from TASKS.md, all rows `todo` (asks first unless `--auto`) |
| PROGRESS.md has todo/in-progress/review rows | run | `xwf run <slug>`; the first run creates the branch and worktree |
| PROGRESS.md rows all `done` | finish | `xwf finish <slug>` |
| SPEC.md `Status: approved`, no TASKS.md | plan | `xwf plan <slug>` |
| SPEC.md `Status: draft` (or only REQUEST.md) | spec | continue the interview / ask for approval (`stages/feature.md` steps 7-9) |
| none | — | ask for a request (`xwf feature <request>`) |

## 5. Global rules

- Each stage checks its precondition; if unmet, refuse and name the command to run instead.
- Read a stage file only when that stage starts.
- Subagents never see these files; every subagent brief must be self-contained (format in `stages/run.md`).
- Only the orchestrator writes PROGRESS.md, TASKS.md, and SPEC.md.
- Stage files by explicit path; never `git add -A` or `git add .`.
- Follow the repo's existing commit-message convention; never add co-author trailers.
- Never hand-edit generated files (changelogs, version manifests, lockfiles) unless the repo maintains them by hand. Lockfiles change only through the package manager (`reference/files.md`).
- Never push to a remote unless the user asks (`auto_pr=true` counts as asking, for the feature branch only); never force-push; never merge into a feature's base branch without the user's explicit yes.
