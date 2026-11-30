# Manifests, lockfiles, conflict hot spots

## Manifest / lockfile pairs

| Manifest | Lockfile |
|---|---|
| `package.json` | `package-lock.json`, `yarn.lock`, `pnpm-lock.yaml`, `bun.lock`, `bun.lockb` |
| `pyproject.toml` | `poetry.lock`, `uv.lock`, `pdm.lock` |
| `Pipfile` | `Pipfile.lock` |
| `Cargo.toml` | `Cargo.lock` |
| `go.mod` | `go.sum` |
| `Gemfile` | `Gemfile.lock` |
| `composer.json` | `composer.lock` |
| `pom.xml` | none |
| `build.gradle`, `build.gradle.kts`, `gradle/libs.versions.toml` | `gradle.lockfile` (only when dependency locking is used) |
| `*.csproj` | `packages.lock.json` |
| `pubspec.yaml` | `pubspec.lock` |
| `mix.exs` | `mix.lock` |
| `Package.swift` | `Package.resolved` |

Use the lockfile the repo already has.

## Rules
- plan: a task that adds, removes or changes dependencies lists the manifest and its lockfile in Files.
- Subagents let the package manager update the lockfile; never hand-edit it.
- review: never fail a task for a lockfile change the package manager produced when the matching manifest is in its Files; commit it with the task.

## Likely cross-feature conflict hot spots
Flag these in the cross-feature check even when only one feature lists them:
- Lockfiles and dependency manifests.
- Migrations: same directory means numbering/heads clashes (Flyway `V<N>__`, Django `NNNN_`, Alembic heads, `schema.rb`/`structure.sql`).
- Generated files (codegen output, API clients, snapshots).
- Central registries: route tables, DI/module registration, index barrels, plugin/command lists.
- `CHANGELOG` and similar append-only files.
