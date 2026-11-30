---
name: xwf
description: Spec-first feature workflow (init, feature, auto, plan, run, review, finish). Manual only; use ONLY when the user explicitly invokes /xwf.
argument-hint: "[init | feature <request> | auto <request> | plan | run [--auto] | review [task-id] | finish] [slug]"
disable-model-invocation: true
---

# xwf

Spec-first feature workflow: interview -> SPEC.md (user approval) -> TASKS.md -> tiered subagent execution with per-task review -> finish.

Arguments: `$ARGUMENTS` (the arguments the user passed to `/xwf`; if not substituted, read them from the user's message).

All paths below (`scripts/`, `stages/`, `reference/`, `templates/`) are relative to this skill's directory, the directory this SKILL.md was loaded from.

## 1. Resolve trackers

Per feature the tracker files are `REQUEST.md`, `SPEC.md`, `TASKS.md`, `PROGRESS.md`.

Run `scripts/resolve.sh [slug]` from inside the target project repo (pass the slug when known). It prints `key=value` lines:

- `root`: repo root.
- `layout`: `workflow` (trackers in `.workflow/<slug>/`, many features coexist) or `root` (trackers at the repo root, one feature at a time).
- `dir`: tracker directory for this invocation.
- `mode`: `unset`, `untracked`, or `tracked`.
- `ignore_source`: `<file>:<line>:<pattern>` of the ignore rule that makes trackers untracked; empty otherwise.
- `features`: comma-separated existing feature slugs (`root` for root layout with an open feature); empty if none.

Act on `mode`:

- `unset` -> read `stages/init.md` and follow it first, then continue with the dispatched stage.
- `untracked` -> NEVER stage or commit tracker files.
- `tracked` -> commit tracker updates together with the task they belong to.

Any `error=` line -> stop and report the error to the user. Do not continue.

Git ignore rules are the only source of truth for mode. Do not create a config file.

## 2. Dispatch

Dispatch on the first word of the arguments the user passed:

- `init`, `feature`, `auto`, `plan`, `run`, `review`, `finish` -> read `stages/<word>.md` and follow it.
- Empty -> detect the stage of each open feature (table below), report its status, offer the next stage, and continue on confirmation.
- Anything else -> treat all arguments as a feature request; read `stages/feature.md` and follow it.

Slug selection (open feature = a slug in `features` whose `SPEC.md` is not `Status: finished`):

1. An explicit slug argument wins.
2. Else, if exactly one open feature exists in `features`, use it.
3. Else, if several are open, list them and ask the user which one.
4. With the slug chosen, re-run `scripts/resolve.sh <slug>` so `dir` points at that feature's tracker directory.

## 3. Stage detection

Detect from the tracker files in `dir` (per feature in `features` when no slug is chosen). Check rows top to bottom; the first match wins:

| Files | Stage | Next |
|---|---|---|
| SPEC.md `Status: finished` | closed | none (not an open feature) |
| any PROGRESS.md row `blocked` | blocked | show blocker, ask the user |
| PROGRESS.md has todo/in-progress/review rows | run | resume run |
| PROGRESS.md rows all `done` | finish | finish |
| SPEC.md `Status: approved`, no TASKS.md | plan | plan |
| SPEC.md `Status: draft` (or only REQUEST.md) | spec | continue interview / ask approval |
| none | — | ask for a request |

## 4. Global rules

- Each stage checks its precondition; if unmet, refuse and name the command to run instead.
- Subagents never see this skill; every subagent brief must be self-contained (format in `stages/run.md`).
- Only the orchestrator writes PROGRESS.md, TASKS.md, and SPEC.md.
- Stage files by explicit path; never `git add -A` or `git add .`.
- Follow the repo's existing commit-message convention; never add co-author trailers.
- Never hand-edit generated files (changelogs, version manifests, lockfiles) unless the repo maintains them by hand.
