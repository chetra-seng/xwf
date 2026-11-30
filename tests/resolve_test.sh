#!/usr/bin/env bash
# Tests for scripts/resolve.sh using isolated temporary git repos.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
resolve="$here/../scripts/resolve.sh"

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
  git -C "$repo" init -q
  repo=$(cd "$repo" && pwd -P)
}

global_excludes() {
  printf '%s\n' "$1" > "$(dirname "$gcfg")/excludes"
  git config --file "$gcfg" core.excludesFile "$(dirname "$gcfg")/excludes"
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
export GIT_CEILING_DIRECTORIES="$base"
run "$base"
check "not a repo" "$out" 2 "$code" "error=not-a-git-repo"
unset GIT_CEILING_DIRECTORIES

new_repo; run "$repo" "Bad_Slug"
check "invalid slug" "$out" 2 "$code" "error=invalid-slug"

new_repo; run "$repo"
check "unset" "$out" 0 "$code" "root=$repo" "layout=workflow" "dir=$repo/.workflow" "mode=unset" "ignore_source=" "features="
expected_order=$'root\nlayout\ndir\nmode\nignore_source\nfeatures'
[[ "$(cut -d= -f1 <<<"$out")" == "$expected_order" ]] && echo "PASS key order exact" || { echo "FAIL key order exact"; failures=$((failures + 1)); }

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

new_repo; global_excludes "/REQUEST.md"; touch "$repo/SPEC.md"; run "$repo"
check "anchored global /REQUEST.md -> root" "$out" 0 "$code" "layout=root" "mode=untracked" "features=root"

new_repo; global_excludes "SPEC.md"; run "$repo"
check "unanchored global SPEC.md -> workflow untracked" "$out" 0 "$code" "layout=workflow" "mode=untracked" "ignore_source=$(dirname "$gcfg")/excludes:1:SPEC.md"

new_repo; mkdir -p "$repo/.workflow/alpha" "$repo/.workflow/beta-2"; touch "$repo/.workflow/file.md"; run "$repo"
check "features listing" "$out" 0 "$code" "features=alpha,beta-2"

new_repo; mkdir -p "$repo/sub/deep"; run "$repo/sub/deep" my-feature
check "dir with slug" "$out" 0 "$code" "root=$repo" "dir=$repo/.workflow/my-feature"

if [[ $failures -gt 0 ]]; then
  echo "$failures failure(s)"
  exit 1
fi
echo "all passed"
