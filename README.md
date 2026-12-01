# xwf

xwf makes your coding agent agree on a spec with you before it writes any code. It ships as a set of [Agent Skills](https://agentskills.io) and is built for Claude Code and omp. Other harnesses that support Agent Skills, such as Codex, Cursor, and OpenCode, can load it too, but support there is experimental for now (see below).

Here's how a feature goes:

1. **`/xwf-feature`** asks you questions and writes a `SPEC.md`. Nothing gets built until you approve it.
2. **`/xwf-plan`** splits the spec into small tasks.
3. **`/xwf-run`** gives each task to a subagent and reviews the result.
4. **`/xwf-finish`** rebases, runs your tests, and merges back into the branch you started from once you say yes.

Every feature gets its own branch (`xwf/<base>/<slug>`, where `<base>` is the branch you started from) and its own git worktree, so you can work on a few at once without them stepping on each other.

## Install

**Claude Code**

```text
/plugin marketplace add chetra-seng/xwf
/plugin install xwf@xwf
```

Plugin commands are namespaced: `/xwf:feature`, `/xwf:run`, and so on.

**Codex, Cursor, OpenCode, and others** (experimental, needs Node.js 22.20+)

```sh
npx skills add chetra-seng/xwf
```

Commands are `/xwf-feature`, `/xwf-run`, and so on. Add `-g` to install for your user instead of the current project.

These harnesses aren't tested yet. `/xwf-run` needs a subagent tool, and without omp installed it can't pick a model per level, so every task runs on the default model. The suggested models (`haiku`, `sonnet`, `opus`) are Claude names, so type your harness's model ids in `/xwf-setup`.

**omp, or if you'd rather update with `git pull`**

```sh
git clone https://github.com/chetra-seng/xwf.git && cd xwf
mkdir -p ~/.agents/skills && for s in standalone/*/; do ln -sfn "$PWD/$s" ~/.agents/skills/"$(basename "$s")"; done
```

For Claude Code, use `~/.claude/skills` instead. In omp the commands are `/skill:xwf-feature` and so on. Start a new session afterwards so the skills get picked up.

**Then run `/xwf-setup` once.** It asks about each setting and suggests a default. The other commands won't run until you've done this.

## Commands

| Command | What it does |
|---|---|
| `/xwf` | Shows where each open feature is and suggests the next step |
| `/xwf-setup` | First-run setup |
| `/xwf-init` | Decides how git treats tracker files: track them, ignore them just for you, or ignore them for the team (see [Tracker files](#tracker-files)) |
| `/xwf-feature <request>` | Creates the branch and worktree, saves your request as `REQUEST.md`, interviews you, writes `SPEC.md`. Takes request text or a path to a `REQUEST.md` file |
| `/xwf-plan` | Turns the approved spec into `TASKS.md` |
| `/xwf-run [--auto] [--parallel]` | Runs the tasks through subagents and reviews each one |
| `/xwf-review [task-id]` | Reviews one task again, or the whole feature against the spec |
| `/xwf-finish` | Tests, rebases, tests again, then asks before merging |
| `/xwf-auto <request>` | Does all of the above in one go. Takes several requests the same way as `/xwf-feature` |
| `/xwf-config` | Shows or changes settings |

To start several features at once, quote each request or pass several `REQUEST.md` paths. This works for `/xwf-feature` and `/xwf-auto`:

```text
/xwf-feature "add CSV export to reports" "dark mode toggle in settings"
/xwf-feature docs/requests/export.md docs/requests/dark-mode.md
```

xwf confirms the list and a slug for each, then takes the features one at a time. Each one gets its own branch, worktree, interview, and spec approval. Unquoted text is always treated as one request. `/xwf-auto` asks for every spec approval first, then plans, runs, and finishes the features one after another; a blocked feature doesn't stop the rest.

`/xwf-auto` still stops for you to approve each spec, unless you pass `--no-gate` (save that for small, obvious changes). `/xwf-finish` always asks before it merges or deletes anything.

## Configuration

Settings live in three files, like Claude Code's: **user** (`~/.xwf/settings.json`, just you), **project** (`.xwf/settings.json`, committed for the team), and **local** (`.xwf/settings.local.json`, just you in this repo). Local beats project, project beats user. xwf needs [`jq`](https://jqlang.org) to read them.

`/xwf-setup` fills in your user file on first run. After that, use `/xwf-config`:

```text
/xwf-config                                       walk through every setting
/xwf-config baseBranch develop --project          set one directly
```

For every setting and what it does, see [docs/configuration.md](docs/configuration.md).

## Good to know

- **Reviews and retries.** If a task fails review, the findings go back to the same subagent. After two failures it moves up to the next model. If the task itself is wrong (say, a broken test command), xwf stops and asks you instead of retrying.
- **Worktrees in Claude Code** live outside your session's directory. Run `/add-dir <worktree>` so edits there don't prompt for permission.
- **New worktrees only have tracked files.** xwf offers to install dependencies and copy ignored files like `.env` before the first test run.
- **Parallel features** can clash over dev server ports or test databases. xwf warns you when it spots this, but it won't touch your config.

## Tracker files

Each feature keeps `REQUEST.md` (your request, word for word), `SPEC.md`, `TASKS.md`, and `PROGRESS.md` in `.workflow/<slug>/` inside its worktree. `/xwf-init` asks how git should treat them:

| Option | What it does |
|---|---|
| Track in git | Commits `.workflow/.gitkeep`. Tracker files are committed on the feature branch along with the work |
| Ignore just for me | Adds `.workflow/` to `.git/info/exclude` (shared by all worktrees). Commits nothing |
| Ignore for the team | Adds `.workflow/` to `.gitignore` and commits it |

If your ignore rules already ignore a root-level `REQUEST.md`, xwf keeps tracker files untracked at the worktree root and doesn't ask. Run `/xwf-init` again at any time to see the current mode.

## Contributing

Contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
