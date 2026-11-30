# Configuration

xwf stores its settings as git config keys under `xwf.*`. There's no config file, and nothing gets committed to your repo.

## First run

Run `/xwf-setup` once after installing (`/xwf:setup` with the Claude Code plugin, `/skill:xwf-setup` in omp). Every other command except `/xwf-config` will refuse to run until you do.

Setup asks you:

1. Where to save: **global** (all your repos, suggested) or **this repo**. Pass `--global` or `--repo` to skip this question.
2. One question per setting, each with a suggested answer. On a first run that's the default, and after that it's your current value.
3. Whether the summary looks right before it saves anything.

When omp is installed, the model questions suggest the newest matching model id and list the other models omp offers.

You can run `/xwf-setup` again at any time to go through all the settings.

## Changing a setting

Run `/xwf-config` with no arguments and it walks you through it: it shows your current values and where each one comes from, asks whether to save globally or for this repo, then asks what to change.

Or pass the change directly:

```text
/xwf-config launcher omp --global                      use omp's task tool everywhere
/xwf-config midModel anthropic/claude-sonnet-5-5       MID model for this repo
/xwf-config highModel anthropic/claude-opus-5-5 --global
/xwf-config launcher --unset --global                  back to the default
```

Key names aren't fussy: `launcher`, `xwf.midModel`, and `midmodel` all work. Changes take effect on the next xwf command, so you don't need to restart anything.

Plain git works too:

```sh
git config --get-regexp '^xwf\.'                     # see what's set
git config --global xwf.launcher omp                 # set for all repos
git config xwf.midModel anthropic/claude-sonnet-5-5  # set for this repo
git config --global --unset xwf.launcher             # back to the default
```

## Settings

| Key | Default | What it does |
|---|---|---|
| `xwf.lowModel` | `haiku` | Model for LOW (easy) tasks |
| `xwf.midModel` | `sonnet` | Model for MID tasks |
| `xwf.highModel` | `opus` | Model for HIGH (hard) tasks |
| `xwf.launcher` | `auto` | How subagents start (see below) |
| `xwf.worktreeRoot` | parent of your main checkout | Where `/xwf-feature` creates worktrees. Relative paths resolve from the main checkout |
| `xwf.baseBranch` | the branch you're on | Which branch features start from and merge back into (see below) |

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

To always start from (and merge into) one branch, set it for the repo:

```text
/xwf-config baseBranch main
```

If you set it globally, every repo needs a branch with that name. Slugs must be unique across bases, so you can't have `dark-mode` on `main` and on `develop` at the same time.

Branches from older versions of xwf are named `xwf/<slug>`. xwf stops when it finds one and shows the rename, for example `git branch -m xwf/dark-mode xwf/main/dark-mode`. Its worktree moves along with it.

### Worktrees

Each feature's worktree is created at `<xwf.worktreeRoot>/<repo>-xwf-<slug>`:

```
~/code/myapp                  main checkout
~/code/myapp-xwf-dark-mode    worktree on xwf/main/dark-mode
~/code/myapp-xwf-csv-export   worktree on xwf/develop/csv-export
```

Changing `xwf.worktreeRoot` only affects new features. Existing worktrees stay where they are.

## Where settings live

| Scope | File | Applies to |
|---|---|---|
| global | `~/.gitconfig` | all your repos |
| this repo | `<repo>/.git/config` | this repo and its worktrees. Wins over global |

Neither file is committed, so your settings stay yours.
