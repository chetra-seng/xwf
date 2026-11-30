#!/usr/bin/env bash
# Resolve xwf tracker layout, git mode and feature worktree for the current repo.
# Works from the main checkout and from any linked worktree.
# Usage: resolve.sh [slug]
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

# Settings from the user, project and local settings files (scripts/settings.sh).
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
settings=$(cd "$root" && bash "$here/settings.sh" show) || { printf '%s\n' "$settings"; exit 2; }
launcher="" low_model="" mid_model="" high_model="" worktree_root="" base_branch="" setup_version="" project_ignored=""
while IFS=$'\t' read -r key scope value; do
  case "$key" in
    launcher) launcher=$value ;;
    lowModel) low_model=$value ;;
    midModel) mid_model=$value ;;
    highModel) high_model=$value ;;
    worktreeRoot) worktree_root=$value ;;
    baseBranch) base_branch=$value ;;
    setupVersion) setup_version=$value ;;
    ignored) project_ignored=$value ;;
  esac
done <<<"$settings"
if [[ ! "$launcher" =~ ^(auto|omp|headless)$ ]]; then
  echo "error=invalid-launcher"
  exit 2
fi
# First-run setup marker in the user file: setupVersion must be an integer >= 1.
setup=no
if [[ "$setup_version" =~ ^[0-9]+$ && ! "$setup_version" =~ ^0+$ ]]; then
  setup=yes
fi

slug_re='^[a-z0-9][a-z0-9-]*$'

# The main checkout is the first entry of `git worktree list`.
main_root=$(git -C "$root" worktree list --porcelain | sed -n '1s/^worktree //p')

default_branch=""
if ref=$(git -C "$root" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null); then
  default_branch=${ref#origin/}
fi
if [[ -z "$default_branch" ]]; then
  for b in "$(git -C "$root" config --get init.defaultBranch || true)" main master trunk; do
    if [[ -n "$b" ]] && git -C "$root" show-ref -q --verify "refs/heads/$b"; then
      default_branch=$b
      break
    fi
  done
fi

branch=$(git -C "$root" branch --show-current)

# Prints "<file>:<line>:<pattern>" of the first matching ignore rule, or nothing.
ignore_source_for() {
  local out
  out=$(git -C "$root" check-ignore -v -- "$1" 2>/dev/null || true)
  [[ -n "$out" ]] && printf '%s' "${out%%$'\t'*}"
  return 0
}

ignore_source=""
slugs=()

# Feature branches xwf/<base>/<slug>, with or without a worktree.
# Old-style xwf/<slug> branches (no base) are reported so the user can rename them.
legacy=()
feature_branch=""
while IFS= read -r ref; do
  s=${ref#refs/heads/xwf/}
  if [[ "$s" == */* ]]; then
    [[ "${s##*/}" =~ $slug_re ]] || continue
    slugs+=("${s##*/}")
    if [[ -n "$slug" && "${s##*/}" == "$slug" ]]; then
      # Slugs are unique across bases; two branches for one slug cannot be resolved.
      if [[ -n "$feature_branch" ]]; then
        echo "error=ambiguous-slug"
        exit 2
      fi
      feature_branch=${ref#refs/heads/}
    fi
  elif [[ "$s" =~ $slug_re ]]; then
    legacy+=("xwf/$s")
  fi
done < <(git -C "$root" for-each-ref --format='%(refname)' refs/heads/xwf/)

if git -C "$root" check-ignore -q -- REQUEST.md; then
  layout=root
  mode=untracked
  ignore_source=$(ignore_source_for REQUEST.md)
else
  layout=workflow
  probe=.workflow/__xwf_probe__/SPEC.md
  if git -C "$root" check-ignore -q -- "$probe"; then
    mode=untracked
    ignore_source=$(ignore_source_for "$probe")
  elif [[ -n "$(git -C "$root" ls-files -- .workflow)" ]]; then
    mode=tracked
  else
    mode=unset
  fi
  # Tracker directories in this checkout (merged history, or kept copies).
  if [[ -d "$root/.workflow" ]]; then
    for d in "$root"/.workflow/*/; do
      [[ -d "$d" ]] || continue
      name=${d%/}
      name=${name##*/}
      [[ "$name" =~ $slug_re ]] && slugs+=("$name")
    done
  fi
fi

features=""
if [[ ${#slugs[@]} -gt 0 ]]; then
  features=$(printf '%s\n' "${slugs[@]}" | LC_ALL=C sort -u | paste -sd, -)
fi
legacy_branches=""
if [[ ${#legacy[@]} -gt 0 ]]; then
  legacy_branches=$(printf '%s\n' "${legacy[@]}" | paste -sd, -)
fi

if [[ "$layout" == root ]]; then
  dir=$root
else
  dir=$root/.workflow
fi

printf 'root=%s\nmain_root=%s\ndefault_branch=%s\nbase_branch=%s\nbranch=%s\nlayout=%s\nmode=%s\nignore_source=%s\nfeatures=%s\nlegacy_branches=%s\nlauncher=%s\nlow_model=%s\nmid_model=%s\nhigh_model=%s\nsetup=%s\nproject_ignored=%s\n' \
  "$root" "$main_root" "$default_branch" "$base_branch" "$branch" "$layout" "$mode" "$ignore_source" "$features" \
  "$legacy_branches" "$launcher" "$low_model" "$mid_model" "$high_model" "$setup" "$project_ignored"

if [[ -z "$slug" ]]; then
  printf 'dir=%s\n' "$dir"
  exit 0
fi

feature_base=""
feature_branch_exists=no
if [[ -n "$feature_branch" ]]; then
  feature_branch_exists=yes
  feature_base=${feature_branch#xwf/}
  feature_base=${feature_base%/*}
fi

# Worktree that has the feature branch checked out (skip stale entries whose path is gone).
worktree=""
worktree_exists=no
if [[ -n "$feature_branch" ]]; then
  wt=""
  while IFS= read -r line; do
    case "$line" in
      "worktree "*) wt=${line#worktree } ;;
      "branch refs/heads/$feature_branch")
        if [[ -d "$wt" ]]; then
          worktree=$wt
          worktree_exists=yes
        fi
        ;;
    esac
  done < <(git -C "$root" worktree list --porcelain)
fi

if [[ "$worktree_exists" == no ]]; then
  base=$worktree_root
  if [[ "$base" == "~/"* ]]; then
    base=$HOME/${base#"~/"}
  fi
  if [[ -z "$base" ]]; then
    base=$(dirname "$main_root")
  elif [[ "$base" != /* ]]; then
    base=$main_root/$base
  fi
  if [[ -d "$base" ]]; then
    base=$(cd "$base" && pwd -P)
  fi
  worktree=$base/$(basename "$main_root")-xwf-$slug
fi

if [[ "$layout" == root ]]; then
  dir=$worktree
elif [[ "$worktree_exists" == yes ]]; then
  dir=$worktree/.workflow/$slug
elif [[ -d "$root/.workflow/$slug" ]]; then
  dir=$root/.workflow/$slug
else
  dir=$worktree/.workflow/$slug
fi

printf 'dir=%s\nfeature_branch=%s\nfeature_base=%s\nfeature_branch_exists=%s\nworktree=%s\nworktree_exists=%s\n' \
  "$dir" "$feature_branch" "$feature_base" "$feature_branch_exists" "$worktree" "$worktree_exists"
