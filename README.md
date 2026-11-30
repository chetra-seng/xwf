# xwf

A spec-first feature workflow packaged as agent skills, for Claude Code, omp, and any harness that reads Agent Skills.

```
interview -> SPEC.md (you approve) -> TASKS.md -> subagents per task, each reviewed -> finish (rebase, test, merge)
```

Each feature gets its own git branch (`xwf/<slug>`) and its own worktree, so you can work on several features at once and merge them one at a time.

Every command is its own skill, so each one shows up in the slash menu. All commands run only when you type them: `disable-model-invocation: true` keeps the model from starting them on its own.

## Install

Pick one path. Which one suits you:

| Harness | Recommended path |
|---|---|
| Claude Code | 1. Plugin marketplace |
| Codex, Cursor, OpenCode, and other Agent Skills harnesses (also Claude Code) | 2. `npx skills add` |
| omp, or anyone who wants updates through `git pull` | 3. Manual clone + symlink |

### 1. Claude Code plugin marketplace

```text
/plugin marketplace add chetra-seng/xwf
/plugin install xwf@xwf
```

The shell equivalents are `claude plugin marketplace add chetra-seng/xwf` and `claude plugin install xwf@xwf`.

- **Commands you see:** `/xwf:xwf`, `/xwf:setup`, `/xwf:init`, `/xwf:feature`, `/xwf:plan`, `/xwf:run`, `/xwf:review`, `/xwf:finish`, `/xwf:auto`, `/xwf:config`. Plugin commands are always namespaced. Bare `/xwf` also works, because no built-in uses that name. Bare `/run`, `/plan`, `/init`, `/review`, and `/config` don't reach xwf, because Claude Code's own commands already use those names.
- **Update:** `/plugin marketplace update xwf`, or `claude plugin update xwf@xwf`. You can also turn on auto-update for the marketplace in `/plugin` → Marketplaces.
- **Uninstall:** `/plugin uninstall xwf@xwf`, or `claude plugin uninstall xwf@xwf`. Then `/plugin marketplace remove xwf` if you want the marketplace gone too.

### 2. `npx skills add` (Claude Code, Codex, Cursor and others)

Uses the [skills CLI](https://github.com/vercel-labs/skills). It needs Node.js 22.20 or later.

```sh
npx skills add chetra-seng/xwf                                   # pick skills and agents interactively
npx skills add chetra-seng/xwf --skill '*' -a claude-code -g -y  # everything, for Claude Code, user-wide
npx skills add chetra-seng/xwf --list                            # list without installing
```

Drop `-g` to install into the current project instead. Use `-a codex`, `-a cursor`, and so on for other agents.

- **Commands you see:** `/xwf`, `/xwf-setup`, `/xwf-init`, `/xwf-feature`, `/xwf-plan`, `/xwf-run`, `/xwf-review`, `/xwf-finish`, `/xwf-auto`, `/xwf-config`. In other harnesses, use that harness's way of invoking a skill by name.
- **Update:** `npx skills update` (add `-g` for user-wide installs).
- **Uninstall:** `npx skills remove xwf xwf-setup xwf-init xwf-feature xwf-plan xwf-run xwf-review xwf-finish xwf-auto xwf-config` (add `-g` for user-wide installs).

Each skill is self-contained: it carries its own copy of the shared stage files, so installing a single skill still works.

### 3. Manual clone + symlink (omp, or `git pull` updates)

```sh
git clone https://github.com/chetra-seng/xwf.git
cd xwf

# omp (user skills in ~/.agents/skills)
mkdir -p ~/.agents/skills && for s in standalone/*/; do ln -sfn "$PWD/$s" ~/.agents/skills/"$(basename "$s")"; done

# Claude Code (user skills in ~/.claude/skills)
mkdir -p ~/.claude/skills && for s in standalone/*/; do ln -sfn "$PWD/$s" ~/.claude/skills/"$(basename "$s")"; done
```

Start a new session afterwards so the skill list is rescanned.

- **Commands you see:** Claude Code: `/xwf`, `/xwf-run`, and so on. omp: `/skill:xwf`, `/skill:xwf-run`, and so on.
- **Update:** `git pull` in the clone. Run the link loop again only if a release adds a skill.
- **Uninstall:** `rm ~/.agents/skills/xwf ~/.agents/skills/xwf-*` (or the same under `~/.claude/skills`), then delete the clone.

An earlier version linked the repo root as one `xwf` skill. Remove that link (`rm ~/.agents/skills/xwf`) before running the loop. `ln -sfn` replaces it for you.

## Commands

Names below use the skill-install form. With the plugin, use `/xwf:<command>` instead (`/xwf-run` → `/xwf:run`, `/xwf` → `/xwf:xwf` or `/xwf`).

| Command | What it does |
|---|---|
| `/xwf` | Shows the stage of each open feature (and its worktree) and offers the next step |
| `/xwf <request>` | Same as `/xwf-feature <request>` |
| `/xwf-setup [--global \| --repo]` | First-run setup: asks for each setting one at a time with a suggested default. Other commands refuse to run until it's done |
| `/xwf-init` | Decides where tracker files live and whether git tracks them |
| `/xwf-feature <request>` | Creates branch `xwf/<slug>` and its worktree, interviews you, writes `SPEC.md`, and waits for your approval |
| `/xwf-plan [slug]` | Splits the approved spec into tasks (`TASKS.md`, `PROGRESS.md`) and warns about file overlap with other open features |
| `/xwf-run [--auto] [--parallel] [slug]` | Runs the tasks through subagents and reviews each one |
| `/xwf-review [task-id] [slug]` | Re-reviews one task, or the whole feature against the spec |
| `/xwf-finish [slug]` | Runs the full suite, rebases onto the default branch, runs the suite again, then asks before merging and cleaning up |
| `/xwf-auto <request> [--no-gate]` | Runs feature -> plan -> run --auto -> finish in one go |
| `/xwf-config [<key> <value> \| <key> --unset] [--global]` | Shows xwf settings and changes them for this repo or globally (see [Configuration](#configuration)) |

`auto` still stops for spec approval. `--no-gate` skips that stop; use it only for small, well-defined changes. `finish` always asks before it merges and before it removes the worktree or branch, including under `auto`.

`argument-hint` shows the expected arguments as you type. Claude Code skills can't complete argument values such as feature slugs, so run `/xwf` to see them.

## Configuration

Settings are git config keys under `xwf.*`. There is no config file, and nothing is committed to your repo.

### First run: `/xwf-setup`

Run `/xwf-setup` once after installing (`/xwf:setup` with the plugin, `/skill:xwf-setup` in omp). Until you do, every other xwf command except `/xwf-config` stops and asks you to run it.

1. It asks where to save: **global** (every repo, suggested) or **this repo**. Pass `--global` or `--repo` to skip the question.
2. It asks one question per setting, with a suggested answer you can accept as is: the current value, or the default below on a first run.
   1. Launcher: `auto`.
   2. LOW model: `haiku`.
   3. MID model: `sonnet`.
   4. HIGH model: `opus`.
   5. Worktree location: next to the main checkout.

   When omp is installed, the model questions suggest the newest matching exact id (for example `anthropic/claude-sonnet-…`) and list the other models omp offers.
3. It shows a summary and asks before saving. Then it saves each value with `git config`, plus `xwf.setupVersion = 1` to mark setup as done.

Run it again any time to go through every setting; your current values are suggested.

### Change one setting with `/xwf-config`

The command is `/xwf-config` with skill installs, `/xwf:config` with the Claude Code plugin, and `/skill:xwf-config` in omp.

Run it without arguments to be guided:

1. It shows every setting with its current value and where that value comes from (`global`, `local` for this repo, or the default).
2. It asks where to save: **this repo** or **global** (every repo). Outside a git repo, it always saves globally.
3. It asks which settings to change. For models it offers a list per level: the models `omp models` reports when omp is installed, otherwise `haiku`, `sonnet`, `opus`, or any model id you type.
4. It checks the values, saves them with `git config`, and shows the values xwf will now use.

Or pass the change directly:

```text
/xwf-config launcher omp --global                      use omp's task tool in every repo
/xwf-config midModel anthropic/claude-sonnet-5-5       MID model for this repo (asks repo or global)
/xwf-config highModel anthropic/claude-opus-5-5 --global
/xwf-config launcher --unset --global                  back to the default
```

Key names work with or without the `xwf.` prefix and in any case (`launcher`, `xwf.midModel`, `midmodel`). Changes apply from the next xwf command; nothing needs a restart.

### Settings

| Key | Values | Default | What it changes |
|---|---|---|---|
| `xwf.launcher` | `auto`, `omp`, `headless` | `auto` | How subagents are started (see below) |
| `xwf.lowModel` | model name or `provider/model-id` | `haiku` | Model for LOW tasks |
| `xwf.midModel` | same | `sonnet` | Model for MID tasks |
| `xwf.highModel` | same | `opus` | Model for HIGH tasks |
| `xwf.worktreeRoot` | directory | parent of the main checkout | Where `/xwf-feature` creates worktrees; a relative path resolves from the main checkout |

Launcher values:

| Value | Inside omp | In Claude Code or another harness |
|---|---|---|
| `auto` | omp's task tool; subagents show in the Agent Hub (Alt+A) | `omp -p` processes if omp is installed, else Claude Code's subagent tool |
| `omp` | omp's task tool only | same as `auto` |
| `headless` | `omp -p` processes only: no Agent Hub entry, output goes to a log file | `omp -p` processes; without omp, falls back to Claude Code's subagent tool |

Inside omp, give models as exact `provider/model-id` (`omp models anthropic` lists them). Short names such as `sonnet` work everywhere else.

### How the settings are used

- **When they are read:** every xwf command starts by running `scripts/resolve.sh`, which reads the `xwf.*` keys and fills in the defaults. To see what xwf will use, run `/xwf-config` and change nothing.
- **Models:** `/xwf-plan` gives each task a level. `/xwf-run` starts that task's subagent on the level's model. After two failed reviews at one level, the task moves up a level and its new subagent uses that level's model.
- **Inside omp:** before it starts subagents, `/xwf-run` writes three agent files, `.omp/agents/xwf-low.md`, `xwf-mid.md` and `xwf-high.md`, in the repo where you started omp. Each is pinned to its level's model, and each subagent is started as one of these agents. omp runs an agent on the model in its file, so you don't change your omp config. xwf adds the files to `.git/info/exclude`, so they never show in `git status`. It rewrites them when a model setting changes, so don't edit them by hand.
- **Worktrees:** `/xwf-feature` creates a feature's worktree at `<xwf.worktreeRoot>/<repo>-xwf-<slug>`. Existing worktrees stay where they are.

### Where settings are stored

| Scope | File | Applies to |
|---|---|---|
| global | `~/.gitconfig` | every repo |
| this repo | `<repo>/.git/config` | this repo and all its worktrees; wins over global |

Neither file is committed, so your settings don't reach your team. You can also manage them with plain git:

```sh
git config --get-regexp '^xwf\.'               # what is set (repo and global)
git config --global xwf.launcher omp           # set globally
git config xwf.midModel anthropic/claude-sonnet-5-5   # set for this repo
git config --global --unset xwf.launcher       # back to the default
```

## Features, branches and worktrees

`/xwf-feature` starts every feature from the default branch, on a branch named `xwf/<slug>`, in its own worktree:

```
~/code/myapp                  main checkout (default branch)
~/code/myapp-xwf-dark-mode    worktree on xwf/dark-mode
~/code/myapp-xwf-csv-export   worktree on xwf/csv-export
```

- **Location:** worktrees go next to the main checkout and are named `<repo>-xwf-<slug>`. To put them somewhere else, set `xwf.worktreeRoot` (see [Configuration](#configuration)).
- **Claude Code:** the worktree is outside the session's working directory. Run `/add-dir <worktree>` (or start Claude Code inside the worktree) so edits there don't prompt for permission.
- **All later stages for a feature** (plan, run, review, finish) run inside its worktree. Run them from the worktree and the slug is picked up from the branch name.
- **A new worktree has only tracked files.** Before the first test run, xwf installs dependencies with the project's own command (it asks first, except under `--auto`). It lists ignored local config such as `.env` and asks before copying it in.

### Several features in parallel

You can have any number of features open, each in its own worktree and session.

- **Shared ports and databases:** each worktree needs its own dev-server ports and test database if the project's tests use them. xwf doesn't change your config. When it creates a worktree, it warns about obvious clashes: a fixed `PORT`, `server.port`, `ports:` in docker-compose, or a test database URL with a fixed name. Either run one feature's server and tests at a time, or give each worktree its own values, for example through environment variables.
- **Overlapping files:** `/xwf-plan` compares the new feature's task files with those of the other open features. It calls out lockfiles, dependency manifests, and database migration numbering explicitly, since those are the usual merge conflicts.
- **Merging stays serial.** `/xwf-finish` takes a repo-wide merge lock. It rebases the feature onto the latest default branch, reruns the full suite, and asks before it merges (fast-forward by default, or your repo's convention). The next feature to finish rebases onto the updated default branch and reruns its tests before it merges. xwf never force-pushes and never pushes unless you ask.

### Tasks inside a feature

- **Default: one task at a time** in the feature worktree. Review and the task's Verify command run only after the subagent has stopped editing. That matters for compiled stacks such as Maven and Gradle, where a single test compiles the whole module.
- **`/xwf-run --parallel`:** up to 4 tasks at once. Each one gets its own worktree on a branch `xwf-task/<slug>/<ID>`, created from the feature branch. After a task passes review, xwf cherry-picks it onto `xwf/<slug>` one task at a time and reruns its Verify command there. A conflict sends the task back to run again on the updated feature branch.

## Tracker files

Each feature keeps four files: `REQUEST.md`, `SPEC.md`, `TASKS.md` and `PROGRESS.md`. They live in the feature's worktree, in one of two layouts:

- **workflow** (default): `.workflow/<slug>/`.
- **root**: the worktree root. Used only when your git ignore rules already ignore a root-level `REQUEST.md`.

Your git ignore rules decide whether the files are committed. There is no config file.

- **tracked:** each tracker file is committed on the feature branch with the task it belongs to, and merges with the feature as history.
- **untracked:** tracker files are never staged. They exist only in the worktree, so before `finish` removes the worktree it offers to copy them to `.workflow/<slug>/` in the main checkout.

`/xwf-init` sets this up the first time. Run it on the default branch, so new feature branches inherit the setup. It asks you to choose one of three options:

| Option | What init does |
|---|---|
| Track in git | Commits `.workflow/.gitkeep` |
| Ignore just for me | Adds `.workflow/` to `.git/info/exclude` (shared by all worktrees) |
| Ignore for the team | Adds `.workflow/` to `.gitignore` and commits it |

`core/scripts/resolve.sh [slug]` works out the layout, mode, default branch, the feature's branch, and its worktree, and prints them as `key=value` lines. It works from the main checkout and from any worktree.

## Subagents and models

Each task gets a level, and each level maps to a model. These are the defaults; change them in [Configuration](#configuration):

| Level | Model |
|---|---|
| LOW | haiku |
| MID | sonnet |
| HIGH | opus |

With `launcher = auto` (the default), xwf starts each subagent with the first option that works:

1. **omp's task tool**, when xwf is running inside omp. Subagents show in omp's Agent Hub (Alt+A) and run on their level's model through xwf's generated project agents (see [How the settings are used](#how-the-settings-are-used)). No omp config change is needed.
2. **The omp command line**, from any harness where `omp` is installed. It runs `omp -p --model <tier> --cwd <worktree>`, with one session per task so findings can go back to the same subagent. These run headless: they don't appear in omp's Agent Hub (Alt+A) or any terminal pane; each one's output is a log file.
3. **Claude Code's subagent tool**, when omp is not installed.
4. **The default model**, noted in `PROGRESS.md`.

xwf reviews each task as soon as its subagent finishes. It sorts every failure into one of two kinds:

- **`agent`** (the implementation is wrong): the findings go back to the same subagent. After two failures at one level, the task moves up a level and starts again on that level's model. Two failures on opus mark the task `blocked`.
- **`task`** (the task itself is wrong: a broken Verify command, a criterion that contradicts the code or spec, a file missing from its file list): the task is blocked straight away and xwf asks you how to fix the task. It doesn't burn attempts climbing from haiku to opus. Under `--auto`, xwf blocks it, skips the tasks that depend on it, and carries on with the rest.

`PROGRESS.md` tracks attempts per level and in total, in separate columns. When a task adds or changes dependencies, its file list includes both the manifest and the lockfile. A lockfile that the package manager regenerated is not a review failure.

## Layout

```
core/                        shared logic, the single source (edit here)
  CORE.md                    resolve trackers, command names, slug selection, stage detection, global rules
  stages/*.md                one file per command; status.md is the bare /xwf router
  reference/                 difficulty levels, PROGRESS.md format, worktrees, files/lockfiles
  templates/                 SPEC.md, TASKS.md, PROGRESS.md
  scripts/resolve.sh         tracker, mode, and worktree resolver
  scripts/omp-agents.sh      writes the xwf-low/mid/high omp project agents
skills/<command>/SKILL.md    generated: Claude Code plugin wrappers (read core/ via ${CLAUDE_PLUGIN_ROOT})
standalone/<skill>/          generated: self-contained skills for npx skills and symlink installs (wrapper + copy of core/)
.claude-plugin/              plugin.json and marketplace.json
skills.sh.json               points the skills CLI at standalone/
release-please-config.json   release-please settings; .release-please-manifest.json holds the current version
scripts/build.sh             regenerates skills/ and standalone/ from core/; --check fails on drift
tests/                       resolver, build, and install tests
```

Each wrapper is a few lines. It tells the model where xwf home is and which command form to show, then has it read `CORE.md` and its own stage file. Stage files load only when their stage starts, including under `auto`.

Plugin skills are marked `metadata.internal`, so the skills CLI lists only the standalone ones.

## Development

Edit only `core/`. Then:

```sh
scripts/build.sh          # regenerate skills/ and standalone/
tests/resolve_test.sh     # resolver, including worktree cases
tests/omp_agents_test.sh  # omp project agent writer
tests/build_test.sh       # generated trees match core/, names, paths, manifests
tests/install_test.sh     # optional, needs network: npx skills list/install, plugin details
```

CI runs `resolve_test.sh`, `omp_agents_test.sh` and `build_test.sh`, so a stale `standalone/` copy fails the build.

## Releases

[release-please](https://github.com/googleapis/release-please) handles versions. Commit with [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`, `feat!:` for breaking changes). Each push to `main` updates an open release PR that bumps `version` in `.claude-plugin/plugin.json` and adds a `CHANGELOG.md` entry. Merging that PR tags `vX.Y.Z` and publishes the GitHub release. Plugin users stay on a version until it changes, so release by merging the PR. Before 1.0.0, breaking changes bump the minor version.

The repo setting Actions → General → "Allow GitHub Actions to create and approve pull requests" must be on; the workflow uses the built-in `GITHUB_TOKEN`. Release PRs opened by that token don't trigger the test workflow. They only change the version and changelog, and the push to `main` after merging runs the tests as usual.
