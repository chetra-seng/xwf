# Worktrees

Shared worktree conventions. Stages link to these sections instead of repeating them.

## Layout & naming

- Feature: branch `xwf/<base>/<slug>`, created by `xwf feature` from its base branch (the `baseBranch` setting, else the branch the user is on); worktree at `worktree` from `bash scripts/resolve.sh <slug>`. The base is part of the branch name so `xwf finish` knows where to merge; slugs stay unique across bases.
- Default worktree path: sibling of the main checkout, `<parent of main_root>/<basename main_root>-xwf-<slug>`. Override the parent with the `worktreeRoot` setting, user or local scope only (`xwf config`; relative paths are relative to the main checkout).
- Task worktrees (only `xwf run --parallel`): branch `xwf-task/<slug>/<ID>` from the current tip of `feature_branch`, path `<worktree>-<ID>`. xwf owns these branches: delete them with `git branch -D` after integration or reset. Never `--force`/`-D` anything else without asking.
- Once the slug is chosen, every git command, script, subagent and Verify for that slug runs inside `worktree` (task worktree for parallel tasks).
- Claude Code: the worktree is outside the session's working directory. Tell the user to run `/add-dir <worktree>` (or start Claude Code inside the worktree) so edits there don't prompt.

## Fresh worktree

A new worktree has only tracked files: no `node_modules`, build output, `.env`.

1. Before the first Verify in a worktree, run the project's install/bootstrap command (from the manifest, README or CI config). Ask first unless `--auto`.
2. Ignored local config the tests need (`.env`, `local.properties`, ...): list the ignored config files in the main checkout (`git -C <main_root> status --ignored --short`, leaving out dependency and build directories), ask before copying them in. Never copy without a yes.

## Shared resources

Two worktrees running tests at once can fight over fixed resources. Detection runs in `xwf feature` after creating the worktree. Warn only; never change config.

Look for:
- fixed ports: `PORT=` in `.env*`, `server.port`, `port:` in vite/webpack/next config, `ports:` in docker-compose, `--port N` in package.json scripts;
- shared test DB/service URLs: `DATABASE_URL`/`TEST_DATABASE_URL`, `spring.datasource.url`, `jdbc:`/`postgres:`/`mysql:`/`mongodb:`/`redis:` URLs with fixed host+db in test config, `config/database.yml` `test:`;
- fixed docker compose project or container names (`name:`, `container_name:`, `COMPOSE_PROJECT_NAME`).

Report once, one line per hit: `<file>:<line>: <what>`, plus one sentence: parallel runs in other worktrees may collide.

## Refresh the base branch

Used by `xwf feature` before branching and by `xwf finish`, for the feature's base branch `<base>`.

1. `<base>` has no upstream (`git rev-parse --abbrev-ref <base>@{upstream}` fails) -> nothing to do.
2. `git fetch <remote>`.
3. Local up to date or ahead -> done. Strictly behind -> fast-forward:
   - checked out in some worktree (`git worktree list --porcelain`): if that checkout is clean, `git -C <that checkout> merge --ff-only <upstream>`;
   - not checked out anywhere: `git fetch . <upstream>:<base>`.
4. Dirty checkout or diverged -> stop and ask. Never push, never force.

## Merge lock

Merges are serial across features.

1. Take: `mkdir "$(git rev-parse --path-format=absolute --git-common-dir)/xwf-merge.lock"`, then write the slug to `owner` inside it.
2. `mkdir` fails (lock exists) -> another feature is merging: show `owner`, ask the user to wait or remove a stale lock.
3. Release: `rm -rf` that directory whenever finish ends, success or not.

## Removing worktrees

Always ask first.

1. `git worktree remove <path>`. Refused (dirty, locked) -> show why; ask before `--force`.
2. Delete `feature_branch`. Run `git branch -d <feature_branch>` in the checkout that has `feature_base` checked out. None has it -> `git merge-base --is-ancestor <feature_branch> <feature_base>` succeeds means it is merged: `git branch -D <feature_branch>`. Refused or not merged -> show why; ask before `-D`.
3. Leftover task worktrees/branches (`git worktree list`, `git branch --list 'xwf-task/<slug>/*'`): remove with `git worktree remove` and `git branch -D` (xwf owns them).
4. Stale entries whose path is gone: `git worktree prune`.
