# xwf

xwf makes your coding agent agree on a spec with you before it writes any code. It ships as a set of [Agent Skills](https://agentskills.io), so it runs in Claude Code, omp, Codex, Cursor, and other harnesses that support them.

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

**Codex, Cursor, OpenCode, and others** (needs Node.js 22.20+)

```sh
npx skills add chetra-seng/xwf
```

Commands are `/xwf-feature`, `/xwf-run`, and so on. Add `-g` to install for your user instead of the current project.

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
| `/xwf-init` | Picks where tracker files live and whether git tracks them |
| `/xwf-feature <request>` | Creates the branch and worktree, interviews you, writes `SPEC.md` |
| `/xwf-plan` | Turns the approved spec into `TASKS.md` |
| `/xwf-run [--auto] [--parallel]` | Runs the tasks through subagents and reviews each one |
| `/xwf-review [task-id]` | Reviews one task again, or the whole feature against the spec |
| `/xwf-finish` | Tests, rebases, tests again, then asks before merging |
| `/xwf-auto <request>` | Does all of the above in one go |
| `/xwf-config` | Shows or changes settings |

`/xwf-auto` still stops for you to approve the spec, unless you pass `--no-gate` (save that for small, obvious changes). `/xwf-finish` always asks before it merges or deletes anything.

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
- **Tracker files** (`SPEC.md`, `TASKS.md`, `PROGRESS.md`) go in `.workflow/<slug>/` by default. `/xwf-init` lets you choose whether to commit them.

## Contributing

Contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
