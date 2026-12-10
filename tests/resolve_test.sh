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
  export HOME="$base/home"
  mkdir -p "$HOME"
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

# record <branch> <base>: marks a branch as an xwf feature with that base, as `xwf feature` does.
record() { git -C "$repo" config "branch.$1.xwfBase" "$2"; }

# put <user|project|local> <json>: writes that settings file.
put() {
  local f
  case "$1" in
    user) f="$HOME/.xwf/settings.json" ;;
    project) f="$repo/.xwf/settings.json" ;;
    local) f="$repo/.xwf/settings.local.json" ;;
  esac
  mkdir -p "$(dirname "$f")"
  printf '%s\n' "$2" > "$f"
}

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
export HOME="$base/home"
export GIT_CEILING_DIRECTORIES="$base"
run "$base"
check "not a repo" "$out" 2 "$code" "error=not-a-git-repo"
unset GIT_CEILING_DIRECTORIES

new_repo; run "$repo" "Bad_Slug"
check "invalid slug" "$out" 2 "$code" "error=invalid-slug"

new_repo; run "$repo"
check "unset" "$out" 0 "$code" "root=$repo" "main_root=$repo" "default_branch=" "base_branch=" "branch_prefix=xwf/" "branch=main" "layout=workflow" "dir=$repo/.workflow" "mode=unset" "ignore_source=" "features=" "legacy_branches=" "project_ignored="
expected_order=$'root\nmain_root\ndefault_branch\nbase_branch\nbranch_prefix\nbranch\nlayout\nmode\nignore_source\nfeatures\nlegacy_branches\nlauncher\nchore_model\nlow_model\nmid_model\nhigh_model\nchore_effort\nlow_effort\nmid_effort\nhigh_effort\ntuios\nauto_pr\nsetup\nproject_ignored\ndir'
[[ "$(cut -d= -f1 <<<"$out")" == "$expected_order" ]] && echo "PASS key order exact" || { echo "FAIL key order exact"; failures=$((failures + 1)); }
check "settings defaults" "$out" 0 "$code" "launcher=auto" "chore_model=haiku" "low_model=haiku" "mid_model=sonnet" "high_model=opus" "chore_effort=" "low_effort=" "mid_effort=" "high_effort=" "tuios=auto" "auto_pr=false" "setup=no"

new_repo; put user '{"choreModel":"cheap/mini:minimal","lowModel":"haiku:low","midModel":"ollama/qwen3:8b","highModel":"anthropic/claude-opus-5-5:xhigh"}'; run "$repo"
check "effort split from model" "$out" 0 "$code" "chore_model=cheap/mini" "chore_effort=minimal" "low_model=haiku" "low_effort=low" "mid_model=ollama/qwen3:8b" "mid_effort=" "high_model=anthropic/claude-opus-5-5" "high_effort=xhigh"

new_repo; put project '{"tuios":"off","autoPr":true}'; run "$repo"
check "tuios and autoPr from settings" "$out" 0 "$code" "tuios=off" "auto_pr=true"

new_repo; put local '{"tuios":"tmux"}'; run "$repo"
check "invalid tuios" "$out" 2 "$code" "error=invalid-tuios"

new_repo; put local '{"autoPr":"yes"}'; run "$repo"
check "invalid autoPr" "$out" 2 "$code" "error=invalid-auto-pr"

new_repo
put user '{"launcher":"headless","midModel":"user/mid","baseBranch":"main"}'
put project '{"launcher":"omp","highModel":"anthropic/claude-opus-5-5","baseBranch":"develop"}'
put local '{"baseBranch":"release/2.0","branchPrefix":"feat/"}'
run "$repo"
check "settings: local > project > user > default" "$out" 0 "$code" "launcher=omp" "low_model=haiku" "mid_model=user/mid" "high_model=anthropic/claude-opus-5-5" "base_branch=release/2.0" "branch_prefix=feat/"

new_repo; put user '{"setupVersion":1}'; run "$repo"
check "setup: user version 1" "$out" 0 "$code" "setup=yes"

new_repo; put project '{"setupVersion":1}'; put local '{"setupVersion":1}'; run "$repo"
check "setup: only the user file counts" "$out" 0 "$code" "setup=no"

new_repo; put user '{"setupVersion":0}'; run "$repo"
check "setup: version 0" "$out" 0 "$code" "setup=no"

new_repo; put user '{"setupVersion":"abc"}'; run "$repo"
check "setup: non-numeric" "$out" 0 "$code" "setup=no"

new_repo; put user '{"setupVersion":2}'; run "$repo"
check "setup: user version 2" "$out" 0 "$code" "setup=yes"

new_repo; put local '{"launcher":"tmux"}'; run "$repo"
check "invalid launcher" "$out" 2 "$code" "error=invalid-launcher"

new_repo; put local '{"branchPrefix":"feat"}'; run "$repo"
check "branch prefix without a trailing slash" "$out" 2 "$code" "error=invalid-branch-prefix"

new_repo; put project '{"launcher":'; run "$repo"
check "invalid settings file" "$out" 2 "$code" "error=invalid-settings" "settings_file=$repo/.xwf/settings.json"

new_repo; put project '["launcher"]'; run "$repo"
check "settings file that is not an object" "$out" 2 "$code" "error=invalid-settings"

new_repo; commit_init; run "$repo" my-feature
expected_order=$'root\nmain_root\ndefault_branch\nbase_branch\nbranch_prefix\nbranch\nlayout\nmode\nignore_source\nfeatures\nlegacy_branches\nlauncher\nchore_model\nlow_model\nmid_model\nhigh_model\nchore_effort\nlow_effort\nmid_effort\nhigh_effort\ntuios\nauto_pr\nsetup\nproject_ignored\ndir\nfeature_branch\nfeature_base\nfeature_branch_exists\nworktree\nworktree_exists'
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
check "anchored global /REQUEST.md -> root; not run yet, dir in the main checkout" "$out" 0 "$code" "layout=root" "mode=untracked" "features=" "worktree=$(dirname "$repo")/repo-xwf-root-feat" "dir=$repo/.workflow/root-feat"
wt="$(dirname "$repo")/repo-xwf-root-feat"; git -C "$repo" worktree add -q -b xwf/root-feat "$wt" main; record xwf/root-feat main; run "$repo" root-feat
check "root layout with a worktree -> dir is the worktree" "$out" 0 "$code" "layout=root" "worktree_exists=yes" "dir=$wt"

new_repo; global_excludes "SPEC.md"; run "$repo"
check "unanchored global SPEC.md -> workflow untracked" "$out" 0 "$code" "layout=workflow" "mode=untracked" "ignore_source=$(dirname "$gcfg")/excludes:1:SPEC.md"

new_repo; mkdir -p "$repo/.workflow/alpha" "$repo/.workflow/beta-2"; touch "$repo/.workflow/file.md"; run "$repo"
check "features listing" "$out" 0 "$code" "features=alpha,beta-2"

new_repo; mkdir -p "$repo/sub/deep"; run "$repo/sub/deep" my-feature
check "dir with slug, not run yet -> main checkout" "$out" 0 "$code" "root=$repo" "feature_branch=" "feature_base=" "feature_branch_exists=no" "worktree=$(dirname "$repo")/repo-xwf-my-feature" "worktree_exists=no" "dir=$repo/.workflow/my-feature"

# A feature not run yet keeps its trackers in the main checkout; other worktrees see it there.
new_repo; commit_init; mkdir -p "$repo/.workflow/pending"; wt="$(dirname "$repo")/repo-xwf-other"
git -C "$repo" worktree add -q -b xwf/other "$wt" main; record xwf/other main; run "$wt"
check "pending feature listed from another worktree" "$out" 0 "$code" "features=other,pending"
run "$wt" pending
check "pending feature dir from another worktree" "$out" 0 "$code" "feature_branch_exists=no" "worktree_exists=no" "dir=$repo/.workflow/pending"
run "$wt" fresh
check "new slug from another worktree -> main checkout" "$out" 0 "$code" "dir=$repo/.workflow/fresh"

# Linked worktree for feature "foo".
new_repo; commit_init; wt="$(dirname "$repo")/repo-xwf-foo"
git -C "$repo" worktree add -q -b xwf/foo "$wt" main; record xwf/foo main
[[ -f "$wt/.git" ]] && echo "PASS worktree .git is a file" || { echo "FAIL worktree .git is a file"; failures=$((failures + 1)); }
run "$wt"
check "inside worktree" "$out" 0 "$code" "root=$wt" "main_root=$repo" "branch=xwf/foo" "default_branch=main" "mode=unset" "features=foo" "dir=$wt/.workflow"
run "$repo" foo
check "slug with worktree, from main checkout" "$out" 0 "$code" "feature_branch=xwf/foo" "feature_base=main" "feature_branch_exists=yes" "worktree=$wt" "worktree_exists=yes" "dir=$wt/.workflow/foo"
run "$wt" foo
check "slug with worktree, from the worktree" "$out" 0 "$code" "root=$wt" "worktree=$wt" "dir=$wt/.workflow/foo"
exclude=$(cd "$wt" && git rev-parse --path-format=absolute --git-path info/exclude)
[[ "$exclude" == "$repo/.git/info/exclude" ]] && echo "PASS info/exclude via --git-path is shared" || { echo "FAIL info/exclude via --git-path ($exclude)"; failures=$((failures + 1)); }
echo ".workflow/" >> "$exclude"; run "$wt"
check "untracked via shared info/exclude, from worktree" "$out" 0 "$code" "mode=untracked"
grep -q '^ignore_source=.*info/exclude:[0-9]*:.workflow/$' <<<"$out" && echo "PASS worktree info/exclude source" || { echo "FAIL worktree info/exclude source"; failures=$((failures + 1)); }

new_repo; mkdir -p "$repo/.workflow"; touch "$repo/.workflow/.gitkeep"
git -C "$repo" add .workflow/.gitkeep; git -C "$repo" commit -qm init
wt="$(dirname "$repo")/repo-xwf-foo"; git -C "$repo" worktree add -q -b xwf/foo "$wt" main; record xwf/foo main; run "$wt"
check "tracked, from worktree" "$out" 0 "$code" "mode=tracked"

new_repo; commit_init; git -C "$repo" branch xwf/orphan; record xwf/orphan main; git -C "$repo" branch xwf/Bad_Name; record xwf/Bad_Name main; run "$repo" orphan
check "branch without worktree" "$out" 0 "$code" "features=orphan" "feature_branch_exists=yes" "worktree_exists=no" "worktree=$(dirname "$repo")/repo-xwf-orphan"

new_repo; commit_init; wt="$(dirname "$repo")/repo-xwf-gone"
git -C "$repo" worktree add -q -b xwf/gone "$wt" main; record xwf/gone main; rm -rf "$wt"; run "$repo" gone
check "stale worktree entry counts as missing" "$out" 0 "$code" "worktree_exists=no" "feature_branch_exists=yes"

new_repo; commit_init; git -C "$repo" branch release/2.0; git -C "$repo" branch xwf/hotfix; record xwf/hotfix release/2.0; run "$repo" hotfix
check "base with a slash" "$out" 0 "$code" "features=hotfix" "feature_branch=xwf/hotfix" "feature_base=release/2.0" "feature_branch_exists=yes"

new_repo; commit_init; git -C "$repo" branch develop; git -C "$repo" branch feat/login; record feat/login develop; run "$repo" login
check "custom prefix, base from the record" "$out" 0 "$code" "features=login" "feature_branch=feat/login" "feature_base=develop" "feature_branch_exists=yes" "legacy_branches="

new_repo; commit_init; git -C "$repo" branch feat/mine; record fix/deleted main; run "$repo"
check "branch without record and record without branch are not features" "$out" 0 "$code" "features=" "legacy_branches="

new_repo; commit_init; git -C "$repo" branch xwf/old-feat; git -C "$repo" branch xwf/main/older; git -C "$repo" branch xwf/new-feat; record xwf/new-feat main; run "$repo"
check "unrecorded xwf/ branches are reported, not listed as features" "$out" 0 "$code" "features=new-feat" "legacy_branches=xwf/main/older,xwf/old-feat"

new_repo; commit_init; git -C "$repo" branch feat/dup; record feat/dup main; git -C "$repo" branch fix/dup; record fix/dup main; run "$repo" dup
check "same slug under two prefixes" "$out" 2 "$code" "error=ambiguous-slug" "branches=feat/dup,fix/dup"

new_repo; commit_init; mkdir -p "$repo/.workflow/shipped"; run "$repo" shipped
check "merged tracker dir without worktree" "$out" 0 "$code" "features=shipped" "worktree_exists=no" "dir=$repo/.workflow/shipped"

new_repo; commit_init; mkdir -p "$(dirname "$repo")/wts"; put local '{"worktreeRoot":"../wts"}'; run "$repo" bar
check "worktreeRoot relative to main checkout" "$out" 0 "$code" "worktree=$(dirname "$repo")/wts/repo-xwf-bar"

new_repo; commit_init; mkdir -p "$HOME/wts"; put user '{"worktreeRoot":"~/wts"}'; run "$repo" bar
check "worktreeRoot with ~ in the user file" "$out" 0 "$code" "worktree=$HOME/wts/repo-xwf-bar"

new_repo; commit_init; mkdir -p "$(dirname "$repo")/wts"; put project '{"worktreeRoot":"../wts"}'; run "$repo" bar
check "worktreeRoot in the project file is ignored" "$out" 0 "$code" "project_ignored=worktreeRoot" "worktree=$(dirname "$repo")/repo-xwf-bar"

new_repo; commit_init; wt="$(dirname "$repo")/repo-xwf-foo"; git -C "$repo" worktree add -q -b xwf/foo "$wt" main
put local '{"midModel":"local/mid"}'; run "$wt"
check "repo settings are read from the main checkout" "$out" 0 "$code" "mid_model=local/mid"

new_repo; commit_init; mkdir -p "$repo/.workflow/alpha"; wt="$(dirname "$repo")/repo-xwf-beta"
git -C "$repo" worktree add -q -b xwf/beta "$wt" main; record xwf/beta main; run "$repo"
check "features from dirs and branches, sorted" "$out" 0 "$code" "features=alpha,beta"

if [[ $failures -gt 0 ]]; then
  echo "$failures failure(s)"
  exit 1
fi
echo "all passed"
