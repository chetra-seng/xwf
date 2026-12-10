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
launcher="" chore_model="" low_model="" mid_model="" high_model="" tuios="" auto_pr="" worktree_root="" base_branch="" branch_prefix="" setup_version="" project_ignored=""
while IFS=$'\t' read -r key scope value; do
  case "$key" in
    launcher) launcher=$value ;;
    choreModel) chore_model=$value ;;
    lowModel) low_model=$value ;;
    midModel) mid_model=$value ;;
    highModel) high_model=$value ;;
    tuios) tuios=$value ;;
    autoPr) auto_pr=$value ;;
    worktreeRoot) worktree_root=$value ;;
    baseBranch) base_branch=$value ;;
    branchPrefix) branch_prefix=$value ;;
    setupVersion) setup_version=$value ;;
    ignored) project_ignored=$value ;;
  esac
done <<<"$settings"
if [[ ! "$launcher" =~ ^(auto|omp|headless)$ ]]; then
  echo "error=invalid-launcher"
  exit 2
fi
if [[ ! "$tuios" =~ ^(auto|off)$ ]]; then
  echo "error=invalid-tuios"
  exit 2
fi
if [[ ! "$auto_pr" =~ ^(true|false)$ ]]; then
  echo "error=invalid-auto-pr"
  exit 2
fi
if [[ "$branch_prefix" != */ || "$branch_prefix" == xwf-task/* ]] || ! git check-ref-format --branch "${branch_prefix}x" >/dev/null 2>&1; then
  echo "error=invalid-branch-prefix"
  exit 2
fi
# Model settings are <model>[:<effort>]; a trailing effort level is split off. No suffix: empty effort.
chore_effort="" low_effort="" mid_effort="" high_effort=""
for level in chore low mid high; do
  model_var=${level}_model
  if [[ "${!model_var}" =~ ^(.+):(minimal|low|medium|high|xhigh|max)$ ]]; then
    printf -v "$model_var" '%s' "${BASH_REMATCH[1]}"
    printf -v "${level}_effort" '%s' "${BASH_REMATCH[2]}"
  fi
done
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

# Feature branches: local branches with an xwf base record (git config branch.<name>.xwfBase), whatever
# their prefix. The record says where `xwf finish` merges; the slug is the last path component.
# Branches under xwf/ without a record come from an older xwf; reported so the user can record their base.
legacy=()
matches=()
feature_branch=""
feature_base=""
while IFS= read -r line; do
  key=${line%% *}
  b=${key#branch.}
  b=${b%.xwfbase}
  base=""
  [[ "$line" == *" "* ]] && base=${line#* }
  [[ -n "$base" && "${b##*/}" =~ $slug_re ]] || continue
  git -C "$root" show-ref -q --verify "refs/heads/$b" || continue
  slugs+=("${b##*/}")
  if [[ -n "$slug" && "${b##*/}" == "$slug" ]]; then
    matches+=("$b")
    feature_branch=$b
    feature_base=$base
  fi
done < <(git -C "$root" config --local --get-regexp '^branch\..*\.xwfbase$' || true)

# Slugs are unique across prefixes and bases; two branches for one slug cannot be resolved.
if [[ ${#matches[@]} -gt 1 ]]; then
  printf 'error=ambiguous-slug\nbranches=%s\n' "$(printf '%s\n' "${matches[@]}" | paste -sd, -)"
  exit 2
fi

while IFS= read -r ref; do
  b=${ref#refs/heads/}
  [[ "${b##*/}" =~ $slug_re ]] || continue
  [[ -z "$(git -C "$root" config --local --get "branch.$b.xwfBase" || true)" ]] && legacy+=("$b")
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
fi

# Tracker directories: features not run yet (in the main checkout), merged history or kept copies.
for wf in "$root/.workflow" "$main_root/.workflow"; do
  [[ -d "$wf" ]] || continue
  for d in "$wf"/*/; do
    [[ -d "$d" ]] || continue
    name=${d%/}
    name=${name##*/}
    [[ "$name" =~ $slug_re ]] && slugs+=("$name")
  done
done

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

printf 'root=%s\nmain_root=%s\ndefault_branch=%s\nbase_branch=%s\nbranch_prefix=%s\nbranch=%s\nlayout=%s\nmode=%s\nignore_source=%s\nfeatures=%s\nlegacy_branches=%s\nlauncher=%s\nchore_model=%s\nlow_model=%s\nmid_model=%s\nhigh_model=%s\nchore_effort=%s\nlow_effort=%s\nmid_effort=%s\nhigh_effort=%s\ntuios=%s\nauto_pr=%s\nsetup=%s\nproject_ignored=%s\n' \
  "$root" "$main_root" "$default_branch" "$base_branch" "$branch_prefix" "$branch" "$layout" "$mode" "$ignore_source" "$features" \
  "$legacy_branches" "$launcher" "$chore_model" "$low_model" "$mid_model" "$high_model" "$chore_effort" "$low_effort" "$mid_effort" "$high_effort" "$tuios" "$auto_pr" "$setup" "$project_ignored"

if [[ -z "$slug" ]]; then
  printf 'dir=%s\n' "$dir"
  exit 0
fi

feature_branch_exists=no
[[ -n "$feature_branch" ]] && feature_branch_exists=yes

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

# Before its first `xwf run`, a feature's trackers live in the main checkout; the run moves them into its worktree.
if [[ "$worktree_exists" == yes ]]; then
  if [[ "$layout" == root ]]; then
    dir=$worktree
  else
    dir=$worktree/.workflow/$slug
  fi
elif [[ -d "$main_root/.workflow/$slug" ]]; then
  dir=$main_root/.workflow/$slug
elif [[ -d "$root/.workflow/$slug" ]]; then
  dir=$root/.workflow/$slug
else
  dir=$main_root/.workflow/$slug
fi

printf 'dir=%s\nfeature_branch=%s\nfeature_base=%s\nfeature_branch_exists=%s\nworktree=%s\nworktree_exists=%s\n' \
  "$dir" "$feature_branch" "$feature_base" "$feature_branch_exists" "$worktree" "$worktree_exists"
