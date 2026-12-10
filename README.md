# xwf

xwf makes your coding agent agree on a spec with you before it writes any code. It's a set of [Agent Skills](https://agentskills.io) for Claude Code, Codex, and omp. Cursor, OpenCode, and other Agent Skills harnesses are experimental.

Here's how a feature goes:

1. **`/xwf-feature`** asks you questions and writes a `SPEC.md`. Nothing gets built until you approve it.
2. **`/xwf-plan`** splits the spec into small tasks.
3. **`/xwf-run`** creates the feature's branch and worktree, gives each task to a subagent, and reviews the result.
4. **`/xwf-finish`** rebases, runs your tests, and merges back into the branch you started from once you say yes, or opens a pull request.

The spec and plan are written in your main checkout, and no branch exists yet. The first `/xwf-run` gives the feature its own branch (`xwf/<slug>`, or your own prefix like `feat/<slug>`) and its own git worktree, so you can run a few at once without them stepping on each other. If [tuios](https://github.com/Gaurav-Gosain/tuios) is installed, each feature runs in its own tuios session. xwf remembers which branch each feature started from and merges it back there.

## Install

### Claude Code

```text
/plugin marketplace add chetra-seng/xwf
/plugin install xwf@xwf
```

Plugin commands are namespaced, so you'll type `/xwf:feature`, `/xwf:run`, and so on.

### omp

```sh
omp plugin marketplace add chetra-seng/xwf
omp plugin install xwf@xwf
```

You can do the same from inside a session with `/marketplace add chetra-seng/xwf` and `/marketplace install xwf@xwf`, then run `/reload-plugins` so it shows up. In omp the commands are `/skill:xwf-feature`, `/skill:xwf-run`, and so on.

When a new version comes out, refresh the catalog and upgrade:

```sh
omp plugin marketplace update xwf
omp plugin upgrade xwf@xwf
```

### Codex

The `npx` installer requires Node.js 22.20 or newer.

```sh
npx skills add chetra-seng/xwf -a codex
```

Add `-g` to install for your user instead of just this project. In Codex, invoke `$xwf-setup`, then `$xwf-feature <request>`; `$` or `/skills` opens the skill picker.

`$xwf-run` uses [native Codex subagents](https://learn.chatgpt.com/docs/agent-configuration/subagents): GPT-6 Luna for small tasks, Sol for routine work, and Astra for difficult tasks by default. xwf picks the version available in your session. Use a Codex client with per-agent model selection; to choose a different model, use `$xwf-setup` or `$xwf-config`.

### Cursor, OpenCode, and others (experimental)

You'll need Node.js 22.20 or newer.

```sh
npx skills add chetra-seng/xwf
```

Commands are `/xwf-feature`, `/xwf-run`, and so on. Add `-g` to install for your user instead of just this project.

`/xwf-run` needs a subagent tool or omp installed. A host that cannot select models for subagents uses its default model.

### Manual install

If you'd rather update with `git pull`, clone the repo and link the skills yourself:

```sh
git clone https://github.com/chetra-seng/xwf.git && cd xwf
mkdir -p ~/.agents/skills && for s in standalone/*/; do ln -sfn "$PWD/$s" ~/.agents/skills/"$(basename "$s")"; done
```

For Claude Code, link them into `~/.claude/skills` instead. Start a new session afterwards so the skills get picked up.

If Codex shows an `xwf:` prefix on the linked skills, use `$xwf:xwf-setup`, `$xwf:xwf-run`, and so on. The skill picker shows the exact names.

Stick to one install method. If you link the skills and also install the plugin, you can end up with every command listed twice.

### First run

Run setup once before anything else (`$xwf-setup` in Codex). It walks you through each setting and suggests a default for each. The other commands won't run until you've done this.

## Commands

The table uses the `/xwf-feature` form. In Codex it's `$xwf-feature`, with the Claude Code plugin it's `/xwf:feature`, and in omp it's `/skill:xwf-feature`.

| Command | What it does |
|---|---|
| `/xwf` | Shows where each open feature is and suggests the next step |
| `/xwf-setup` | First-run setup |
| `/xwf-init [track \| ignore-local \| ignore-team]` | Decides how git treats tracker files. Leave the value off and it asks you (see [Tracker files](#tracker-files-and-xwf-init)) |
| `/xwf-feature <request>` | Saves your request as `REQUEST.md`, interviews you, writes `SPEC.md`. Takes request text or a path to a `REQUEST.md` file |
| `/xwf-plan` | Turns the approved spec into `TASKS.md` |
| `/xwf-run [--auto] [--parallel] [--finish] [slug...]` | Creates the branch and worktree on a feature's first run, then runs the tasks through subagents and reviews each one |
| `/xwf-review [task-id]` | Reviews one task again, or the whole feature against the spec |
| `/xwf-finish` | Tests, rebases, tests again, then asks before merging, or opens a pull request |
| `/xwf-auto <request>` | Does all of the above in one go. Takes several requests the same way as `/xwf-feature` |
| `/xwf-config` | Shows or changes settings |

You can start several features at once with `/xwf-feature` or `/xwf-auto`. Quote each request, or pass several `REQUEST.md` paths:

```text
/xwf-feature "add CSV export to reports" "dark mode toggle in settings"
/xwf-feature docs/requests/export.md docs/requests/dark-mode.md
```

xwf shows you the list with a slug for each and checks it with you first. Then it goes through them one at a time, and each feature gets its own interview and spec approval. Text without quotes always counts as a single request.

### Running features

`/xwf-run` takes the features to start. Name one and it runs one; name two and it runs both. Name none and it lists every planned feature and asks whether to run them all:

```text
/xwf-run csv-export
/xwf-run csv-export dark-mode
/xwf-run
```

On a feature's first run, xwf creates its branch and worktree and moves the spec and plan into it. With [tuios](https://github.com/Gaurav-Gosain/tuios) installed, each feature then gets its own tuios session named after its worktree, with your agent (Claude Code, omp, or Codex) running `/xwf-run <slug>` inside it, so the features run side by side and each asks its own questions. Without tuios, or with `/xwf-config tuios off`, they run one after another in your current session. `--finish` carries on into `/xwf-finish` once every task is done.

`/xwf-auto` collects all the spec approvals up front, then plans and runs each feature with `--auto --finish`. After the last approval, the only thing it stops for is `/xwf-finish`, which always asks before it merges or deletes anything (with auto PR on, it opens the pull request without asking). If one feature gets blocked, the rest keep going. You can skip spec approval with `--no-gate`, but save that for small, obvious changes.

### Auto PR

Turn on auto PR and `/xwf-finish` pushes the feature branch and opens a pull request into its base branch with the [GitHub CLI](https://cli.github.com) instead of merging locally, without asking. `/xwf-run` then carries on into `/xwf-finish` by itself once every task is done. It needs `gh` installed and logged in (`gh auth login`):

```text
/xwf-config autoPr true --project
```

The worktree and branch stay until the pull request is merged. Run `/xwf-finish <slug>` then, and it checks the pull request and offers to clean up.

## Tracker files and `/xwf-init`

Each feature keeps `REQUEST.md` (your request, word for word), `SPEC.md`, `TASKS.md`, and `PROGRESS.md` in `.workflow/<slug>/`. Until its first run they sit, uncommitted, in your main checkout; `/xwf-run` moves them into the feature's worktree. `/xwf-init` decides how git treats them. Pass one of these values, or leave it off and xwf asks you:

| Value | What it means |
|---|---|
| `track` | The tracker files are committed on the feature branch along with the work, so your team can see the spec and the task list. `/xwf-run` commits them when it creates the worktree. xwf commits an empty `.workflow/.gitkeep` to set this up |
| `ignore-local` | Git ignores them only on your machine. xwf adds `.workflow/` to `.git/info/exclude` (shared by all your worktrees) and commits nothing |
| `ignore-team` | Git ignores them for everyone. xwf adds `.workflow/` to `.gitignore` and commits that change |

```text
/xwf-init track
/xwf-init ignore-local
```

You don't have to run it yourself: the first command that needs tracker files runs `/xwf-init` for you and asks. It only has to be settled once per repo. After that, `/xwf-init` just tells you which mode you're in, and it won't switch modes for you. If your ignore rules already ignore a root-level `REQUEST.md`, say from a global gitignore, xwf keeps the tracker files untracked at the worktree root and the value has no effect.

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
- **Worktrees in Claude Code** live outside your session's directory. Run `/add-dir <worktree>` so edits there don't prompt for permission. A tuios session started by `/xwf-run` already runs inside the worktree.
- **Worktrees in Codex** need write access for both the session and its subagents. If the sandbox blocks a worktree, approve access when prompted or relaunch with `codex --add-dir <worktree>`.
- **New worktrees only have tracked files.** xwf offers to install dependencies and copy ignored files like `.env` before the first test run.
- **Parallel features** can clash over dev server ports or test databases. xwf warns you when it spots this, but it won't touch your config.

## Contributing

Contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
