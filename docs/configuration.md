# Configuration

xwf keeps its settings in three JSON files, one per scope, like Claude Code's own settings:

| Scope | File | Who it affects | Git | Good for |
|---|---|---|---|---|
| User | `~/.xwf/settings.json` | you, in every repo | outside any repo | your usual models and launcher |
| Project | `<repo>/.xwf/settings.json` | everyone working in the repo | committed | team rules, like which branch features go to |
| Local | `<repo>/.xwf/settings.local.json` | you, in this repo only | hidden from git | trying something out, or personal overrides |

When a setting is in more than one file, **local beats project, and project beats user**. Anything not set anywhere uses the default.

Worktrees read the repo files from your main checkout, so every feature sees the same settings. xwf reads the files with [`jq`](https://jqlang.org), so it needs to be installed.

## First run

Run setup once after installing (`$xwf-setup` in Codex, `/xwf:setup` with the Claude Code plugin, `/skill:xwf-setup` in omp, `/xwf-setup` otherwise). Every other command except config will refuse to run until you do.

Setup asks one question per setting, shows a summary, and saves to your **user** file. Accepting a tier default saves the alias, not a version: `haiku` can resolve to Luna in Codex and Haiku in Claude Code. To pin a version, select or enter its exact model ID instead. Running setup again keeps existing pins unless you change them.

Everyone runs setup once for themselves, even in a repo that has project settings. Your launcher and models depend on your machine. After that, the repo's project and local settings apply on top.

You can run `/xwf-setup` again at any time to go through all the settings.

## Changing a setting

Run `/xwf-config` with no arguments and it walks you through it: it shows each setting, its value, and which file it comes from, asks which scope to save to, then asks what to change.

Or pass the change directly:

```text
/xwf-config launcher omp --user                         use omp's task tool everywhere
/xwf-config baseBranch develop --project                team rule: features go to develop
/xwf-config midModel anthropic/claude-sonnet-5-5 --local   just you, just this repo
/xwf-config launcher --unset --user                     back to the default
```

Without a scope flag, xwf asks. When you save to the project file, xwf offers to commit it. Key names aren't fussy: `launcher`, `xwf.midModel`, and `midmodel` all work. Changes take effect on the next xwf command, so you don't need to restart anything.

## Settings

| Key | Default | Scopes | What it does |
|---|---|---|---|
| `choreModel` | `haiku` | all | Model for CHORE tasks and for reading long test, build and install output, optionally with `:<effort>`. Point it at your cheapest model |
| `lowModel` | `haiku` | all | Model for LOW (easy) tasks, optionally with `:<effort>` |
| `midModel` | `sonnet` | all | Model for MID tasks, optionally with `:<effort>` |
| `highModel` | `opus` | all | Model for HIGH (hard) tasks, optionally with `:<effort>` |
| `launcher` | `auto` | all | How subagents start (see below) |
| `tuios` | `auto` | all | `auto` runs each feature in its own tuios session when tuios is installed; `off` runs them in your current session (see below) |
| `autoPr` | `false` | all | `true` makes `/xwf-finish` open a pull request with `gh` instead of merging locally (see below) |
| `baseBranch` | the branch you're on | all | Which branch features start from and merge back into (see below) |
| `branchPrefix` | `xwf/` | all | Prefix for new feature branches, like `feat/` (see below) |
| `worktreeRoot` | parent of your main checkout | user, local | Where `/xwf-run` creates worktrees. Relative paths resolve from the main checkout |

`worktreeRoot` is a folder on your own machine, so it can't go in the project file. If it's there anyway, xwf ignores it and tells you.

Models can be short names like `sonnet` or full IDs like `anthropic/claude-sonnet-5-5`. Inside omp, xwf resolves aliases to full IDs for its project agents (`omp models anthropic` lists them).

For native Codex subagents, use IDs available in your session, such as `gpt-6-luna`. The short defaults map to Codex model families: `haiku` → Luna, `sonnet` → Sol, `opus` → Astra. xwf picks the first available version listed for that tier in [the launcher reference](../core/reference/difficulty.md). An unavailable explicit model ID is reported rather than replaced.

### Effort

Add `:<effort>` to a model to set how hard its subagents think: `minimal`, `low`, `medium`, `high`, `xhigh` or `max`.

```text
/xwf-config choreModel haiku:low --user
/xwf-config highModel anthropic/claude-opus-5-5:xhigh --user
```

Without a suffix, xwf passes no effort and the launcher uses its own default. Each launcher gets the effort its own way: omp's task tool through the agent file's `thinking-level`, `omp -p` through `--thinking`, Codex through `reasoning_effort`, and Claude Code through the Agent tool's `effort`. A launcher or model that can't take the level runs without it and xwf notes that in `PROGRESS.md`. In Codex, an effort the model rejects stops the launch so you can pick another.

### Models and task levels

`/xwf-plan` gives every task a level, and `/xwf-run` starts that task's subagent on the matching model. If a task fails review twice at one level, it moves up to the next one (CHORE → LOW → MID → HIGH). Two failures on HIGH mark the task as blocked.

CHORE is for mundane work with no design or code logic: typo and doc fixes, version and dependency bumps, formatter or lint autofixes, regenerating generated files, moving files. The CHORE model also reads long command output so your main model doesn't have to: when a review Verify, the dependency install in a new worktree, or the full test suite in `/xwf-finish` prints more than 40 lines, xwf saves it to a log and a CHORE subagent reports the failures, quoted verbatim. The command's exit code still decides pass or fail.

Inside omp, `/xwf-run` writes four agent files (`.omp/agents/xwf-chore.md`, `xwf-low.md`, `xwf-mid.md`, `xwf-high.md`), each pinned to its level's model and effort. That way you don't need to touch your omp config. They're added to `.git/info/exclude` so they never show up in `git status`, and they're rewritten whenever a model setting changes, so don't edit them by hand.

### Launcher

| Value | Inside omp | Inside Codex | Elsewhere |
|---|---|---|---|
| `auto` | omp's task tool (Agent Hub, Alt+A) | Native Codex subagents | `omp -p` if installed, otherwise the host's subagent tool |
| `omp` | omp's task tool only | Same as `auto` | Same as `auto` |
| `headless` | `omp -p` if installed, otherwise omp's task tool | `omp -p` if installed, otherwise native Codex subagents | `omp -p` if installed, otherwise the host's subagent tool |

`omp -p` subagents run in the background with one session per task, so review findings can go back to the same subagent. You won't see them in a terminal pane, only in their log files.

### tuios sessions

`/xwf-run` creates a feature's branch and worktree on its first run. With `tuios` on `auto` (the default) and [tuios](https://github.com/Gaurav-Gosain/tuios) installed, it then starts a tuios session per feature, named after the worktree (`myapp-xwf-dark-mode`). The session runs your agent CLI (`claude`, `omp`, or `codex`, whichever you're using) inside the worktree and types `/xwf-run <slug>` for you, passing on `--auto`, `--parallel` and `--finish`. Open one with `tuios attach <session>`, or switch to it inside tuios.

If a session already has an agent working on that feature, xwf doesn't start a second one. To run features in your current session instead, one after another:

```text
/xwf-config tuios off --local
```

### Auto PR

With `autoPr` set to `true`, `/xwf-finish` still runs the full test suite and rebases, then pushes the feature branch and opens a pull request into its base branch with the [GitHub CLI](https://cli.github.com), without asking. `/xwf-run` carries on into `/xwf-finish` by itself once every task is done, so a feature started in its own tuios session ends with a pull request. A branch that's already been pushed isn't rebased again, so xwf never has to force-push.

Turning it on needs `gh` on your PATH; `/xwf-config` refuses otherwise. `/xwf-finish` also checks `gh auth status` before it starts, so run `gh auth login` once. In the project file it applies to the whole team, so everyone needs `gh`.

The worktree and branch stay until the pull request is merged. Run `/xwf-finish <slug>` again then: it checks the pull request with `gh` and offers to remove the worktree and branch.

### Base branch

By default, a feature starts from the branch you're on when you first run it with `/xwf-run`, and `/xwf-finish` merges it back into that same branch. Your own checkout never gets switched to another branch.

xwf remembers each feature's base in your repo's git config (`branch.<feature branch>.xwfBase`), so the branch name doesn't need to carry it. `/xwf` shows the base next to each feature, and `/xwf-finish` names it before it merges.

To always start from (and merge into) one branch, set it for the repo. Use `--project` to make it a team rule, or `--local` for just you:

```text
/xwf-config baseBranch main --project
```

If you set it in your user file, every repo needs a branch with that name.

### Branch prefix

Feature branches are named `<prefix><slug>`. The prefix is `xwf/` unless you change it:

```
xwf/dark-mode
feat/csv-export
fix/hotfix-login
```

`/xwf-feature` suggests the `branchPrefix` setting when it proposes the slug, and you can pick a different prefix for that one feature. To change the suggestion, for example for a team that names branches `feat/...`:

```text
/xwf-config branchPrefix feat/ --project
```

A prefix has to end with `/`. Before you switch away from `xwf/`, xwf tells you what you're taking on:

- Your own `feat/...` branches sit next to xwf's. If a branch with the name already exists, xwf won't take it over, so you pick another slug or prefix.
- xwf recognises its branches by the base it recorded in this clone's git config, not by the name. Another clone, or a branch you recreate after deleting it, isn't an xwf feature there. Under `xwf/`, xwf notices such a branch and asks for its base. Under other prefixes it just doesn't see it.
- CI, branch protection, and PR rules often act on `feat/` and `fix/`. xwf only pushes when you ask, but a branch pushed for a PR gets that treatment.
- git can't create `feat/<slug>` while a branch named `feat` exists.

Slugs must be unique across prefixes and bases, so you can't have `feat/login` and `fix/login` at the same time.

Branches from older versions of xwf (`xwf/main/dark-mode`, or `xwf/dark-mode`) have no recorded base. xwf stops when it finds one and offers to record it, for example `git config branch.xwf/main/dark-mode.xwfBase main`. The branch keeps its name.

### Worktrees

Each feature's worktree is created at `<worktreeRoot>/<repo>-xwf-<slug>`:

```
~/code/myapp                  main checkout
~/code/myapp-xwf-dark-mode    worktree on xwf/dark-mode
~/code/myapp-xwf-csv-export   worktree on feat/csv-export
```

Changing `worktreeRoot` only affects new features. Existing worktrees stay where they are.

## Upgrading from git config

Older versions of xwf kept settings in git config (`xwf.*` keys in `~/.gitconfig` or `.git/config`). Those are no longer read. Run `/xwf-setup` again, then remove the old keys if you like:

```sh
git config --global --remove-section xwf
git config --remove-section xwf
```
