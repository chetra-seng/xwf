# Contributing

Thanks for wanting to help. Bug reports, ideas, and pull requests are all welcome. For anything bigger than a small fix, opening an issue first is a good idea, so we can talk it through before you spend time on it.

## How the repo is laid out

All the real logic lives in `core/`. `skills/` and `standalone/` are generated from it, so **only edit `core/`**.

```
core/
  CORE.md        shared rules every command reads first
  stages/        one file per command
  reference/     model levels, PROGRESS.md format, worktrees
  templates/     SPEC.md, TASKS.md, PROGRESS.md
  scripts/       resolve.sh, settings.sh and omp-agents.sh
skills/          generated: Claude Code plugin wrappers
standalone/      generated: self-contained skills for npx skills, symlinks and the omp plugin
.omp-plugin/     omp marketplace catalog; points omp at standalone/
scripts/build.sh regenerates skills/ and standalone/
tests/           shell tests
```

## Making a change

After editing `core/`, rebuild and run the tests:

```sh
scripts/build.sh
tests/resolve_test.sh
tests/settings_test.sh
tests/omp_agents_test.sh
tests/build_test.sh
```

Commit the regenerated `skills/` and `standalone/` along with your change. CI runs the same four tests, and `build_test.sh` fails if the generated files are out of date. The scripts need `jq`.

`tests/install_test.sh` checks real installs through `npx skills` and the plugin. It needs network access, so it's optional and not part of CI.

## Commit messages

Use [Conventional Commits](https://www.conventionalcommits.org/): `feat:`, `fix:`, `docs:`, and so on, with `feat!:` for breaking changes. Releases and the changelog are generated from these, so the prefix matters.

## Releases

[release-please](https://github.com/googleapis/release-please) keeps a release PR open on `main`. Merging it bumps the version in `.claude-plugin/plugin.json`, updates `CHANGELOG.md`, and publishes a GitHub release. Before 1.0.0, breaking changes bump the minor version.

## License

By contributing, you agree that your work is released under the [MIT License](LICENSE).
