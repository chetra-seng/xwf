#!/usr/bin/env bash
# Resolve xwf tracker layout and git mode for the current repo.
# Usage: scripts/resolve.sh [slug]
set -euo pipefail

slug="${1:-}"

if ! root=$(git rev-parse --show-toplevel 2>/dev/null); then
  echo "error=not-a-git-repo"
  exit 2
fi

if [[ -n "$slug" && ! "$slug" =~ ^[a-z0-9][a-z0-9-]*$ ]]; then
  echo "error=invalid-slug"
  exit 2
fi

# Prints "<file>:<line>:<pattern>" of the first matching ignore rule, or nothing.
ignore_source_for() {
  local out
  out=$(git -C "$root" check-ignore -v -- "$1" 2>/dev/null || true)
  [[ -n "$out" ]] && printf '%s' "${out%%$'\t'*}"
  return 0
}

ignore_source=""
features=""

if git -C "$root" check-ignore -q -- REQUEST.md; then
  layout=root
  dir=$root
  mode=untracked
  ignore_source=$(ignore_source_for REQUEST.md)
  if [[ -e "$root/SPEC.md" || -e "$root/REQUEST.md" ]]; then
    features=root
  fi
else
  layout=workflow
  if [[ -n "$slug" ]]; then
    dir=$root/.workflow/$slug
  else
    dir=$root/.workflow
  fi
  probe=.workflow/__xwf_probe__/SPEC.md
  if git -C "$root" check-ignore -q -- "$probe"; then
    mode=untracked
    ignore_source=$(ignore_source_for "$probe")
  elif [[ -n "$(git -C "$root" ls-files -- .workflow)" ]]; then
    mode=tracked
  else
    mode=unset
  fi
  if [[ -d "$root/.workflow" ]]; then
    for d in "$root"/.workflow/*/; do
      [[ -d "$d" ]] || continue
      name=${d%/}
      name=${name##*/}
      features=${features:+$features,}$name
    done
  fi
fi

printf 'root=%s\nlayout=%s\ndir=%s\nmode=%s\nignore_source=%s\nfeatures=%s\n' \
  "$root" "$layout" "$dir" "$mode" "$ignore_source" "$features"
