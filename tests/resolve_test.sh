#!/usr/bin/env bash
# Tests for scripts/resolve.sh using isolated temporary git repos.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
resolve="$here/../core/scripts/resolve.sh"

tmpdirs=()
cleanup() { [[ ${#tmpdirs[@]} -gt 0 ]] && rm -rf "${tmpdirs[@]}"; return 0; }
trap cleanup EXIT

export GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
failures=0

# Creates a fresh isolated repo; sets $repo and $gcfg.
new_repo() {
  local base
  base=$(mktemp -d)
  tmpdirs+=("$base")
  gcfg="$base/gitconfig"
  : > "$gcfg"
  export GIT_CONFIG_GLOBAL="$gcfg"
  export XDG_CONFIG_HOME="$base/xdg"
  : > "$base/excludes"
  git config --file "$gcfg" core.excludesFile "$base/excludes"
  repo="$base/repo"
  mkdir -p "$repo"
  git -C "$repo" init -q -b main
  repo=$(cd "$repo" && pwd -P)
}

global_excludes() {
  printf '%s\n' "$1" > "$(dirname "$gcfg")/excludes"
  git config --file "$gcfg" core.excludesFile "$(dirname "$gcfg")/excludes"
}

commit_init() { git -C "$repo" commit -q --allow-empty -m init; }

# check <name> <actual output> <expected exit> <actual exit> <expected lines...>
check() {
  local name=$1 out=$2 want_rc=$3 rc=$4 line ok=1
  shift 4
  [[ "$rc" == "$want_rc" ]] || ok=0
  for line in "$@"; do
    grep -qxF -- "$line" <<<"$out" || ok=0
  done
  if [[ $ok == 1 ]]; then
    echo "PASS $name"
  else
    echo "FAIL $name (exit $rc, want $want_rc)"
    sed 's/^/    /' <<<"$out"
    failures=$((failures + 1))
  fi
}

run() { local rc=0; out=$(cd "$1" && "$resolve" "${@:2}") || rc=$?; code=$rc; }

# not a repo
base=$(mktemp -d); tmpdirs+=("$base")
export GIT_CONFIG_GLOBAL="$base/gitconfig"; : > "$GIT_CONFIG_GLOBAL"
export XDG_CONFIG_HOME="$base/xdg"
export GIT_CEILING_DIRECTORIES="$base"
run "$base"
check "not a repo" "$out" 2 "$code" "error=not-a-git-repo"
unset GIT_CEILING_DIRECTORIES

new_repo; run "$repo" "Bad_Slug"
check "invalid slug" "$out" 2 "$code" "error=invalid-slug"

new_repo; run "$repo"
check "unset" "$out" 0 "$code" "root=$repo" "main_root=$repo" "default_branch=" "base_branch=" "branch=main" "layout=workflow" "dir=$repo/.workflow" "mode=unset" "ignore_source=" "features=" "legacy_branches="
expected_order=$'root\nmain_root\ndefault_branch\nbase_branch\nbranch\nlayout\nmode\nignore_source\nfeatures\nlegacy_branches\nlauncher\nlow_model\nmid_model\nhigh_model\nsetup\ndir'
[[ "$(cut -d= -f1 <<<"$out")" == "$expected_order" ]] && echo "PASS key order exact" || { echo "FAIL key order exact"; failures=$((failures + 1)); }
check "settings defaults" "$out" 0 "$code" "launcher=auto" "low_model=haiku" "mid_model=sonnet" "high_model=opus" "setup=no"

new_repo; git config --global xwf.baseBranch main; git -C "$repo" config xwf.baseBranch release/2.0; run "$repo"
check "base branch: repo overrides global" "$out" 0 "$code" "base_branch=release/2.0"

new_repo; git config --global xwf.launcher headless; git config --global xwf.midModel global/mid
git -C "$repo" config xwf.launcher omp; git -C "$repo" config xwf.highModel anthropic/claude-opus-5-5; run "$repo"
check "settings: repo overrides global" "$out" 0 "$code" "launcher=omp" "low_model=haiku" "mid_model=global/mid" "high_model=anthropic/claude-opus-5-5"

new_repo; git config --global xwf.setupVersion 1; run "$repo"
check "setup: global version 1" "$out" 0 "$code" "setup=yes"

new_repo; git config --global xwf.setupVersion 1; git -C "$repo" config xwf.setupVersion 0; run "$repo"
check "setup: repo 0 overrides global 1" "$out" 0 "$code" "setup=no"

new_repo; git -C "$repo" config xwf.setupVersion abc; run "$repo"
check "setup: non-numeric" "$out" 0 "$code" "setup=no"

new_repo; git -C "$repo" config xwf.setupVersion 2; run "$repo"
check "setup: repo version 2" "$out" 0 "$code" "setup=yes"

new_repo; git -C "$repo" config xwf.launcher tmux; run "$repo"
check "invalid launcher" "$out" 2 "$code" "error=invalid-launcher"

new_repo; commit_init; run "$repo" my-feature
expected_order=$'root\nmain_root\ndefault_branch\nbase_branch\nbranch\nlayout\nmode\nignore_source\nfeatures\nlegacy_branches\nlauncher\nlow_model\nmid_model\nhigh_model\nsetup\ndir\nfeature_branch\nfeature_base\nfeature_branch_exists\nworktree\nworktree_exists'
[[ "$(cut -d= -f1 <<<"$out")" == "$expected_order" ]] && echo "PASS key order exact with slug" || { echo "FAIL key order exact with slug"; failures=$((failures + 1)); }
check "default branch from local main" "$out" 0 "$code" "default_branch=main"

new_repo; commit_init; git -C "$repo" update-ref refs/remotes/origin/develop HEAD
git -C "$repo" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/develop; run "$repo"
check "default branch from origin/HEAD" "$out" 0 "$code" "default_branch=develop"

new_repo; mkdir -p "$repo/.workflow"; touch "$repo/.workflow/.gitkeep"
git -C "$repo" add .workflow/.gitkeep; git -C "$repo" commit -qm init
run "$repo"
check "tracked" "$out" 0 "$code" "layout=workflow" "mode=tracked" "ignore_source="

new_repo; echo ".workflow/" > "$repo/.gitignore"; run "$repo"
check "untracked via .gitignore" "$out" 0 "$code" "layout=workflow" "mode=untracked" "ignore_source=.gitignore:1:.workflow/"

new_repo; echo ".workflow/" >> "$repo/.git/info/exclude"; run "$repo"
check "untracked via info/exclude" "$out" 0 "$code" "layout=workflow" "mode=untracked"
grep -q '^ignore_source=.git/info/exclude:[0-9]*:.workflow/$' <<<"$out" && echo "PASS info/exclude source" || { echo "FAIL info/exclude source"; failures=$((failures + 1)); }

new_repo; global_excludes "REQUEST.md"; run "$repo"
check "root via global REQUEST.md" "$out" 0 "$code" "layout=root" "dir=$repo" "mode=untracked" "ignore_source=$(dirname "$gcfg")/excludes:1:REQUEST.md" "features="

new_repo; global_excludes "/REQUEST.md"; touch "$repo/SPEC.md"; commit_init; run "$repo" root-feat
check "anchored global /REQUEST.md -> root, dir is the worktree" "$out" 0 "$code" "layout=root" "mode=untracked" "features=" "worktree=$(dirname "$repo")/repo-xwf-root-feat" "dir=$(dirname "$repo")/repo-xwf-root-feat"

new_repo; global_excludes "SPEC.md"; run "$repo"
check "unanchored global SPEC.md -> workflow untracked" "$out" 0 "$code" "layout=workflow" "mode=untracked" "ignore_source=$(dirname "$gcfg")/excludes:1:SPEC.md"

new_repo; mkdir -p "$repo/.workflow/alpha" "$repo/.workflow/beta-2"; touch "$repo/.workflow/file.md"; run "$repo"
check "features listing" "$out" 0 "$code" "features=alpha,beta-2"

new_repo; mkdir -p "$repo/sub/deep"; run "$repo/sub/deep" my-feature
check "dir with slug, no worktree yet" "$out" 0 "$code" "root=$repo" "feature_branch=" "feature_base=" "feature_branch_exists=no" "worktree=$(dirname "$repo")/repo-xwf-my-feature" "worktree_exists=no" "dir=$(dirname "$repo")/repo-xwf-my-feature/.workflow/my-feature"

# Linked worktree for feature "foo".
new_repo; commit_init; wt="$(dirname "$repo")/repo-xwf-foo"
git -C "$repo" worktree add -q -b xwf/main/foo "$wt" main
[[ -f "$wt/.git" ]] && echo "PASS worktree .git is a file" || { echo "FAIL worktree .git is a file"; failures=$((failures + 1)); }
run "$wt"
check "inside worktree" "$out" 0 "$code" "root=$wt" "main_root=$repo" "branch=xwf/main/foo" "default_branch=main" "mode=unset" "features=foo" "dir=$wt/.workflow"
run "$repo" foo
check "slug with worktree, from main checkout" "$out" 0 "$code" "feature_branch=xwf/main/foo" "feature_base=main" "feature_branch_exists=yes" "worktree=$wt" "worktree_exists=yes" "dir=$wt/.workflow/foo"
run "$wt" foo
check "slug with worktree, from the worktree" "$out" 0 "$code" "root=$wt" "worktree=$wt" "dir=$wt/.workflow/foo"
exclude=$(cd "$wt" && git rev-parse --path-format=absolute --git-path info/exclude)
[[ "$exclude" == "$repo/.git/info/exclude" ]] && echo "PASS info/exclude via --git-path is shared" || { echo "FAIL info/exclude via --git-path ($exclude)"; failures=$((failures + 1)); }
echo ".workflow/" >> "$exclude"; run "$wt"
check "untracked via shared info/exclude, from worktree" "$out" 0 "$code" "mode=untracked"
grep -q '^ignore_source=.*info/exclude:[0-9]*:.workflow/$' <<<"$out" && echo "PASS worktree info/exclude source" || { echo "FAIL worktree info/exclude source"; failures=$((failures + 1)); }

new_repo; mkdir -p "$repo/.workflow"; touch "$repo/.workflow/.gitkeep"
git -C "$repo" add .workflow/.gitkeep; git -C "$repo" commit -qm init
wt="$(dirname "$repo")/repo-xwf-foo"; git -C "$repo" worktree add -q -b xwf/main/foo "$wt" main; run "$wt"
check "tracked, from worktree" "$out" 0 "$code" "mode=tracked"

new_repo; commit_init; git -C "$repo" branch xwf/main/orphan; git -C "$repo" branch xwf/main/Bad_Name; run "$repo" orphan
check "branch without worktree" "$out" 0 "$code" "features=orphan" "feature_branch_exists=yes" "worktree_exists=no" "worktree=$(dirname "$repo")/repo-xwf-orphan"

new_repo; commit_init; wt="$(dirname "$repo")/repo-xwf-gone"
git -C "$repo" worktree add -q -b xwf/main/gone "$wt" main; rm -rf "$wt"; run "$repo" gone
check "stale worktree entry counts as missing" "$out" 0 "$code" "worktree_exists=no" "feature_branch_exists=yes"

new_repo; commit_init; git -C "$repo" branch release/2.0; git -C "$repo" branch xwf/release/2.0/hotfix; run "$repo" hotfix
check "base with a slash" "$out" 0 "$code" "features=hotfix" "feature_branch=xwf/release/2.0/hotfix" "feature_base=release/2.0" "feature_branch_exists=yes"

new_repo; commit_init; git -C "$repo" branch xwf/old-feat; git -C "$repo" branch xwf/main/new-feat; run "$repo"
check "old-style branch is reported, not listed as a feature" "$out" 0 "$code" "features=new-feat" "legacy_branches=xwf/old-feat"

new_repo; commit_init; git -C "$repo" branch develop; git -C "$repo" branch xwf/main/dup; git -C "$repo" branch xwf/develop/dup; run "$repo" dup
check "same slug on two bases" "$out" 2 "$code" "error=ambiguous-slug"

new_repo; commit_init; mkdir -p "$repo/.workflow/shipped"; run "$repo" shipped
check "merged tracker dir without worktree" "$out" 0 "$code" "features=shipped" "worktree_exists=no" "dir=$repo/.workflow/shipped"

new_repo; commit_init; mkdir -p "$(dirname "$repo")/wts"; git -C "$repo" config xwf.worktreeRoot ../wts; run "$repo" bar
check "xwf.worktreeRoot relative to main checkout" "$out" 0 "$code" "worktree=$(dirname "$repo")/wts/repo-xwf-bar"

new_repo; commit_init; mkdir -p "$repo/.workflow/alpha"; wt="$(dirname "$repo")/repo-xwf-beta"
git -C "$repo" worktree add -q -b xwf/main/beta "$wt" main; run "$repo"
check "features from dirs and branches, sorted" "$out" 0 "$code" "features=alpha,beta"

if [[ $failures -gt 0 ]]; then
  echo "$failures failure(s)"
  exit 1
fi
echo "all passed"
