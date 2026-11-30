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

Run `/xwf-setup` once after installing (`/xwf:setup` with the Claude Code plugin, `/skill:xwf-setup` in omp). Every other command except `/xwf-config` will refuse to run until you do.

Setup asks one question per setting, each with a suggested answer, shows a summary, and saves to your **user** file. When omp is installed, the model questions suggest the newest matching model id and list the other models omp offers.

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
| `lowModel` | `haiku` | all | Model for LOW (easy) tasks |
| `midModel` | `sonnet` | all | Model for MID tasks |
| `highModel` | `opus` | all | Model for HIGH (hard) tasks |
| `launcher` | `auto` | all | How subagents start (see below) |
| `baseBranch` | the branch you're on | all | Which branch features start from and merge back into (see below) |
| `worktreeRoot` | parent of your main checkout | user, local | Where `/xwf-feature` creates worktrees. Relative paths resolve from the main checkout |

`worktreeRoot` is a folder on your own machine, so it can't go in the project file. If it's there anyway, xwf ignores it and tells you.

Models can be short names like `sonnet` or full ids like `anthropic/claude-sonnet-5-5`. **Inside omp, use full ids** (`omp models anthropic` lists them).

### Models and task levels

`/xwf-plan` gives every task a level, and `/xwf-run` starts that task's subagent on the matching model. If a task fails review twice at one level, it moves up to the next one. Two failures on HIGH mark the task as blocked.

Inside omp, `/xwf-run` writes three agent files (`.omp/agents/xwf-low.md`, `xwf-mid.md`, `xwf-high.md`), each pinned to its level's model. That way you don't need to touch your omp config. They're added to `.git/info/exclude` so they never show up in `git status`, and they're rewritten whenever a model setting changes, so don't edit them by hand.

### Launcher

| Value | Inside omp | Anywhere else |
|---|---|---|
| `auto` | omp's task tool. Subagents show up in the Agent Hub (Alt+A) | `omp -p` if omp is installed, otherwise Claude Code's subagent tool |
| `omp` | omp's task tool only | same as `auto` |
| `headless` | `omp -p` only. No Agent Hub entry, output goes to a log file | same as `auto` |

`omp -p` subagents run in the background with one session per task, so review findings can go back to the same subagent. You won't see them in a terminal pane, only in their log files.

### Base branch

By default, a feature starts from the branch you're on when you run `/xwf-feature`, and `/xwf-finish` merges it back into that same branch. Your own checkout never gets switched to another branch.

The base goes into the feature's branch name, `xwf/<base>/<slug>`, so you can always see where a feature will land:

```
xwf/main/dark-mode
xwf/develop/csv-export
xwf/release/2.0/hotfix-login
```

To always start from (and merge into) one branch, set it for the repo. Use `--project` to make it a team rule, or `--local` for just you:

```text
/xwf-config baseBranch main --project
```

If you set it in your user file, every repo needs a branch with that name. Slugs must be unique across bases, so you can't have `dark-mode` on `main` and on `develop` at the same time.

Branches from older versions of xwf are named `xwf/<slug>`. xwf stops when it finds one and shows the rename, for example `git branch -m xwf/dark-mode xwf/main/dark-mode`. Its worktree moves along with it.

### Worktrees

Each feature's worktree is created at `<worktreeRoot>/<repo>-xwf-<slug>`:

```
~/code/myapp                  main checkout
~/code/myapp-xwf-dark-mode    worktree on xwf/main/dark-mode
~/code/myapp-xwf-csv-export   worktree on xwf/develop/csv-export
```

Changing `worktreeRoot` only affects new features. Existing worktrees stay where they are.

## Upgrading from git config

Older versions of xwf kept settings in git config (`xwf.*` keys in `~/.gitconfig` or `.git/config`). Those are no longer read. Run `/xwf-setup` again, then remove the old keys if you like:

```sh
git config --global --remove-section xwf
git config --remove-section xwf
```
