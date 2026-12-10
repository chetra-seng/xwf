# Worktrees

Shared worktree conventions. Stages link to these sections instead of repeating them.

## Layout & naming

- Before the first run: no branch, no worktree. The trackers sit uncommitted in `<main_root>/.workflow/<slug>/`; `SPEC.md` names the planned branch on its `Branch:` line.
- Feature: branch `<prefix><slug>`, created by the feature's first `xwf run` from its base branch (the `baseBranch` setting, else the branch of the checkout `xwf run` runs in). `<prefix>` is picked per feature in `xwf feature`; the suggestion is `branch_prefix` (the `branchPrefix` setting, default `xwf/`). Worktree at `worktree` from `bash scripts/resolve.sh <slug>`; `xwf run` moves the trackers into it.
- Base record: `xwf run` stores the base in the repo's git config, `branch.<feature_branch>.xwfBase` = `<base>`, as it creates the branch. The record is what marks a branch as an xwf feature and tells `xwf finish` where to merge; the name carries neither. `git branch -m` moves the record with the branch, `git branch -d`/`-D` drop it. Slugs stay unique across prefixes and bases.
- Default worktree path: sibling of the main checkout, `<parent of main_root>/<basename main_root>-xwf-<slug>`. Override the parent with the `worktreeRoot` setting, user or local scope only (`xwf config`; relative paths are relative to the main checkout).
- Task worktrees (only `xwf run --parallel`): branch `xwf-task/<slug>/<ID>` from the current tip of `feature_branch`, path `<worktree>-<ID>`. xwf owns these branches: delete them with `git branch -D` after integration or reset. Never `--force`/`-D` anything else without asking.
- Once the slug is chosen, every git command, script, subagent and Verify for that slug runs inside `worktree` (task worktree for parallel tasks).
- Claude Code: the worktree is outside the session's working directory. Tell the user to run `/add-dir <worktree>` (or start Claude Code inside the worktree, as a tuios session from `xwf run` does) so edits there don't prompt.
- Codex: native subagents inherit the session's sandbox. If the feature or parallel task worktrees are outside its writable roots, request the normal approval or tell the user to relaunch with `codex --add-dir <worktree>` for the needed path(s). Keep the sandbox enabled.

## Branch prefix

A prefix ends with `/` (the slug is the branch's last path component) and does not start with `xwf-task/`. `xwf/` keeps xwf's branches apart from everyone else's. Before the user picks any other prefix (in `xwf feature`, or as the `branchPrefix` setting through `xwf config` or `xwf setup`), tell them these risks once, then let them decide:

1. Shared namespace: branches people create by hand (`feat/...`, `fix/...`) live next to xwf's. A branch that already has the name blocks the feature; xwf never adopts it, so pick another slug or prefix.
2. Known only through the local record: xwf finds its features by the base record in this clone's git config, not by the name. Another clone, a teammate's checkout, or a branch recreated after deletion has no record, so xwf does not see the feature there. Under `xwf/` an unrecorded branch is reported so its base can be recorded again; under any other prefix it is silently not a feature.
3. Remote automation: CI, branch protection, PR title or label rules and release tooling often key on prefixes like `feat/` and `fix/`. xwf pushes only when asked, but a branch pushed for a PR gets their treatment.
4. Ref name clash: git cannot create `feat/<slug>` while a branch named `feat` exists (`cannot lock ref`).
5. One slug, one feature: `feat/login` and `fix/login` cannot both be xwf features.

## Fresh worktree

A new worktree has only tracked files: no `node_modules`, build output, `.env`.

1. Before the first Verify in a worktree, run the project's install/bootstrap command (from the manifest, README or CI config); judge its output per `reference/difficulty.md`, "Output checks". Ask first unless `--auto`.
2. Ignored local config the tests need (`.env`, `local.properties`, ...): list the ignored config files in the main checkout (`git -C <main_root> status --ignored --short`, leaving out dependency and build directories), ask before copying them in. Never copy without a yes.

## Shared resources

Two worktrees running tests at once can fight over fixed resources. Detection runs in `xwf run` after creating the worktree. Warn only; never change config.

Look for:
- fixed ports: `PORT=` in `.env*`, `server.port`, `port:` in vite/webpack/next config, `ports:` in docker-compose, `--port N` in package.json scripts;
- shared test DB/service URLs: `DATABASE_URL`/`TEST_DATABASE_URL`, `spring.datasource.url`, `jdbc:`/`postgres:`/`mysql:`/`mongodb:`/`redis:` URLs with fixed host+db in test config, `config/database.yml` `test:`;
- fixed docker compose project or container names (`name:`, `container_name:`, `COMPOSE_PROJECT_NAME`).

Report once, one line per hit: `<file>:<line>: <what>`, plus one sentence: parallel runs in other worktrees may collide.

## Refresh the base branch

Used by `xwf run` before branching and by `xwf finish`, for the feature's base branch `<base>`.

1. `<base>` has no upstream (`git rev-parse --abbrev-ref <base>@{upstream}` fails) -> nothing to do.
2. `git fetch <remote>`.
3. Local up to date or ahead -> done. Strictly behind -> fast-forward:
   - checked out in some worktree (`git worktree list --porcelain`): if that checkout is clean ("Clean checkout"), `git -C <that checkout> merge --ff-only <upstream>`;
   - not checked out anywhere: `git fetch . <upstream>:<base>`.
4. Checkout not clean or diverged -> stop and ask. Never push, never force.

## Clean checkout

A checkout is clean when `git status --porcelain --untracked-files=no` prints nothing. Untracked files, such as the trackers of features not run yet in `<main_root>/.workflow/`, do not count: git itself refuses a merge that would overwrite one.

## Merge lock

Merges are serial across features.

1. Take: `mkdir "$(git rev-parse --path-format=absolute --git-common-dir)/xwf-merge.lock"`, then write the slug to `owner` inside it.
2. `mkdir` fails (lock exists) -> another feature is merging: show `owner`, ask the user to wait or remove a stale lock.
3. Release: `rm -rf` that directory whenever finish ends, success or not.

## Removing worktrees

Always ask first.

1. `git worktree remove <path>`. Refused (dirty, locked) -> show why; ask before `--force`.
2. Delete `feature_branch` (git drops its base record with it). Run `git branch -d <feature_branch>` in the checkout that has `feature_base` checked out. None has it -> `git merge-base --is-ancestor <feature_branch> <feature_base>` succeeds means it is merged: `git branch -D <feature_branch>`. Refused or not merged -> show why; ask before `-D`.
3. Leftover task worktrees/branches (`git worktree list`, `git branch --list 'xwf-task/<slug>/*'`): remove with `git worktree remove` and `git branch -D` (xwf owns them).
4. Stale entries whose path is gone: `git worktree prune`.
