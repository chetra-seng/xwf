# xwf

A spec-first feature workflow packaged as an agent skill, for Claude Code and omp.

It runs only when you invoke it: `/xwf` in Claude Code, `/skill:xwf` in omp. `disable-model-invocation: true` keeps the model from triggering it on its own in both (omp treats it as hidden from the model's skill catalog).

```
interview -> SPEC.md (you approve) -> TASKS.md -> subagents per task, each reviewed -> finish
```

## Install

The repo root is the skill folder. Clone it anywhere, then link it into the skills directory your harness scans:

```sh
git clone https://github.com/chetra-seng/xwf.git
cd xwf

# omp (user skills in ~/.agents/skills)
mkdir -p ~/.agents/skills && ln -s "$PWD" ~/.agents/skills/xwf

# Claude Code (user skills in ~/.claude/skills)
mkdir -p ~/.claude/skills && ln -s "$PWD" ~/.claude/skills/xwf
```

Use either or both. Start a new session afterwards so the skill list is rescanned. To update, `git pull` in the clone.

## Commands

| Command | What it does |
|---|---|
| `/xwf` | Shows the status of each open feature and offers the next step |
| `/xwf init` | Decides where tracker files live and whether git tracks them |
| `/xwf feature <request>` | Interviews you, then writes `SPEC.md` and waits for your approval |
| `/xwf <request>` | Same as `feature` |
| `/xwf plan [slug]` | Splits the approved spec into tasks (`TASKS.md`, `PROGRESS.md`) |
| `/xwf run [--auto] [slug]` | Runs the tasks through subagents and reviews each one |
| `/xwf review [task-id] [slug]` | Re-reviews one task, or the whole feature against the spec |
| `/xwf finish [slug]` | Runs the full test suite and closes the feature |
| `/xwf auto <request> [--no-gate]` | Runs feature -> plan -> run --auto -> finish in one go |

`auto` still stops once, for spec approval. `--no-gate` skips that stop. Use it only for small, well-defined changes.

## Tracker files

Each feature keeps four files: `REQUEST.md`, `SPEC.md`, `TASKS.md` and `PROGRESS.md`. They can live in one of two places:

- **workflow** (default): `.workflow/<slug>/`. Several features can be open at once.
- **root**: the repo root, one feature at a time. Used only when your git ignore rules already ignore a root-level `REQUEST.md`.

Your git ignore rules decide whether the files are committed. There is no config file.

- **tracked**: each tracker file is committed with the task it belongs to. When a feature finishes, its files stay as history.
- **untracked**: tracker files are never staged. When a feature finishes, xwf asks before deleting them.

`/xwf init` sets this up the first time. It asks you to choose one of three options:

| Option | What init does |
|---|---|
| Track in git | Commits `.workflow/.gitkeep` |
| Ignore just for me | Adds `.workflow/` to `.git/info/exclude` |
| Ignore for the team | Adds `.workflow/` to `.gitignore` and commits it |

`scripts/resolve.sh [slug]` works out the layout and mode, and prints them as `key=value` lines.

## Subagents and models

Each task gets a level, and each level maps to a model:

| Level | Model |
|---|---|
| LOW | haiku |
| MID | sonnet |
| HIGH | opus |

xwf starts each subagent with the first option that works:

1. **omp's task tool**, when xwf is running inside omp. It needs `task.perCallModel: on`, with the models listed under `modelRoles` in your omp config, or models you tagged with `^` in your message.
2. **The omp command line**, from any harness where `omp` is installed. It runs `omp -p --model <tier>`, with one session per task so findings can go back to the same subagent.
3. **Claude Code's subagent tool**, when omp is not installed.
4. **The default model**, noted in `PROGRESS.md`.

xwf reviews each task as soon as its subagent finishes.

- **Pass:** xwf commits that task, one commit per task.
- **Fail:** xwf sends the findings back to the same subagent.
- **Two failed attempts:** the task moves up one level and starts again on that level's model.
- **Fails on opus:** the task is marked `blocked`.

## Layout

```
SKILL.md              router: resolves trackers, dispatches to a stage
stages/*.md           one file per command
reference/            difficulty levels, PROGRESS.md format
templates/            SPEC.md, TASKS.md, PROGRESS.md
scripts/resolve.sh    tracker layout and mode resolver
tests/resolve_test.sh resolver tests, isolated from your git config
```

## Tests

```sh
tests/resolve_test.sh
```
