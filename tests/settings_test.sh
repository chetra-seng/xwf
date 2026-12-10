#!/usr/bin/env bash
# Tests for core/scripts/settings.sh using isolated temporary git repos and HOME.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
settings="$here/../core/scripts/settings.sh"

tmpdirs=()
cleanup() { [[ ${#tmpdirs[@]} -gt 0 ]] && rm -rf "${tmpdirs[@]}"; return 0; }
trap cleanup EXIT

export GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
failures=0

# Creates a fresh isolated repo and HOME; sets $repo.
new_repo() {
  local base
  base=$(mktemp -d)
  tmpdirs+=("$base")
  export GIT_CONFIG_GLOBAL="$base/gitconfig"; : > "$GIT_CONFIG_GLOBAL"
  export HOME="$base/home"; mkdir -p "$HOME"
  repo="$base/repo"
  mkdir -p "$repo"
  git -C "$repo" init -q -b main
  git -C "$repo" commit -q --allow-empty -m init
  repo=$(cd "$repo" && pwd -P)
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

ok() {
  local name=$1
  shift
  if "$@" >/dev/null; then echo "PASS $name"; else echo "FAIL $name"; failures=$((failures + 1)); fi
}

# run <dir> <args...>: runs settings.sh in <dir>; sets $out and $code.
run() { local rc=0; out=$(cd "$1" && "$settings" "${@:2}") || rc=$?; code=$rc; }

tab=$'\t'

new_repo; run "$repo" show
check "show: defaults" "$out" 0 "$code" "launcher${tab}default${tab}auto" "choreModel${tab}default${tab}haiku" "lowModel${tab}default${tab}haiku" \
  "midModel${tab}default${tab}sonnet" "highModel${tab}default${tab}opus" "tuios${tab}default${tab}auto" \
  "autoPr${tab}default${tab}false" "worktreeRoot${tab}default${tab}" \
  "baseBranch${tab}default${tab}" "branchPrefix${tab}default${tab}xwf/" "setupVersion${tab}user${tab}"

# PATH dirs with the tools settings.sh needs, without gh, and with a stub gh.
nogh=$(mktemp -d); tmpdirs+=("$nogh")
for t in bash jq git sed cat dirname mkdir mktemp mv grep tr tail touch; do ln -s "$(type -P "$t")" "$nogh/$t"; done
withgh=$(mktemp -d); tmpdirs+=("$withgh")
printf '#!/bin/sh\nexit 0\n' > "$withgh/gh"; chmod +x "$withgh/gh"

new_repo
run "$repo" set user tuios off
check "tuios off" "$out" 0 "$code" "file=$HOME/.xwf/settings.json"
run "$repo" set user tuios tmux
check "invalid tuios" "$out" 2 "$code" "error=invalid-tuios"
run "$repo" set user autoPr yes
check "invalid autoPr" "$out" 2 "$code" "error=invalid-auto-pr"
PATH="$nogh" run "$repo" set user autoPr true
check "autoPr true without gh" "$out" 2 "$code" "error=gh-missing"
ok "refused autoPr leaves it unset" jq -e 'has("autoPr") | not' "$HOME/.xwf/settings.json"
PATH="$nogh" run "$repo" set user autoPr false
check "autoPr false without gh" "$out" 0 "$code" "file=$HOME/.xwf/settings.json"
PATH="$withgh:$nogh" run "$repo" set project autoPr true
check "autoPr true with gh" "$out" 0 "$code" "file=$repo/.xwf/settings.json"
ok "autoPr stored as a boolean" jq -e '.autoPr == true' "$repo/.xwf/settings.json"
run "$repo" show
check "autoPr shown" "$out" 0 "$code" "autoPr${tab}project${tab}true" "tuios${tab}user${tab}off"

new_repo
run "$repo" set user midModel user/mid
check "set user" "$out" 0 "$code" "file=$HOME/.xwf/settings.json"
run "$repo" set project midModel project/mid
check "set project" "$out" 0 "$code" "file=$repo/.xwf/settings.json"
run "$repo" show
check "project wins over user" "$out" 0 "$code" "midModel${tab}project${tab}project/mid"
run "$repo" set local midModel local/mid
check "set local" "$out" 0 "$code" "file=$repo/.xwf/settings.local.json"
run "$repo" show
check "local wins over project" "$out" 0 "$code" "midModel${tab}local${tab}local/mid"
ok "local file hidden from git" grep -qxF '/.xwf/settings.local.json' "$repo/.git/info/exclude"
ok "project file visible to git" test -n "$(git -C "$repo" status --porcelain -- .xwf/settings.json)"
ok "local file not listed by git" test -z "$(git -C "$repo" status --porcelain -- .xwf/settings.local.json)"
run "$repo" set local midModel other/mid
ok "exclude line written once" test "$(grep -cxF '/.xwf/settings.local.json' "$repo/.git/info/exclude")" == 1
run "$repo" unset local midModel
run "$repo" show
check "unset local falls back to project" "$out" 0 "$code" "midModel${tab}project${tab}project/mid"
ok "unset keeps other keys and valid JSON" jq -e '. == {}' "$repo/.xwf/settings.local.json"

new_repo
run "$repo" set user XWF.BaseBranch develop
check "key: any case, xwf. prefix" "$out" 0 "$code" "file=$HOME/.xwf/settings.json"
ok "key stored canonically" jq -e '.baseBranch == "develop"' "$HOME/.xwf/settings.json"
run "$repo" set user setupVersion 1
ok "setupVersion stored as a number" jq -e '.setupVersion == 1' "$HOME/.xwf/settings.json"
run "$repo" set project branchPrefix feat/
check "branch prefix in project scope" "$out" 0 "$code" "file=$repo/.xwf/settings.json"
ok "branch prefix stored" jq -e '.branchPrefix == "feat/"' "$repo/.xwf/settings.json"

new_repo
run "$repo" set user colour blue
check "unknown key" "$out" 2 "$code" "error=invalid-key"
run "$repo" set user launcher tmux
check "invalid launcher" "$out" 2 "$code" "error=invalid-launcher"
run "$repo" set user midModel "a b"
check "model with a space" "$out" 2 "$code" "error=invalid-model"
run "$repo" set user midModel ":high"
check "effort without a model" "$out" 2 "$code" "error=invalid-model"
run "$repo" set user midModel "sonnet:"
check "model with a trailing colon" "$out" 2 "$code" "error=invalid-model"
run "$repo" set user midModel "sonnet:high"
check "model with effort" "$out" 0 "$code" "file=$HOME/.xwf/settings.json"
ok "model with effort stored" jq -e '.midModel == "sonnet:high"' "$HOME/.xwf/settings.json"
run "$repo" unset user midModel
run "$repo" set user ChoreModel "cheap/model:low"
ok "chore model stored" jq -e '.choreModel == "cheap/model:low"' "$HOME/.xwf/settings.json"
run "$repo" unset user choreModel
run "$repo" set user baseBranch xwf/main/x
check "base branch inside xwf/" "$out" 2 "$code" "error=invalid-base-branch"
run "$repo" set user baseBranch "bad..name"
check "base branch not a valid ref" "$out" 2 "$code" "error=invalid-base-branch"
run "$repo" set user branchPrefix feat
check "branch prefix without a trailing slash" "$out" 2 "$code" "error=invalid-branch-prefix"
run "$repo" set user branchPrefix "bad..prefix/"
check "branch prefix not a valid ref" "$out" 2 "$code" "error=invalid-branch-prefix"
run "$repo" set user branchPrefix xwf-task/
check "branch prefix inside xwf-task/" "$out" 2 "$code" "error=invalid-branch-prefix"
run "$repo" set user midModel ""
check "empty value" "$out" 2 "$code" "error=invalid-value"
run "$repo" set project worktreeRoot ../wts
check "worktreeRoot refused in project" "$out" 2 "$code" "error=key-not-allowed-in-scope"
run "$repo" set local setupVersion 1
check "setupVersion only in user" "$out" 2 "$code" "error=key-not-allowed-in-scope"
run "$repo" set team midModel x
check "unknown scope" "$out" 2 "$code" "error=invalid-scope"
ok "refused writes create nothing" test ! -e "$repo/.xwf"

new_repo
mkdir -p "$repo/.xwf"; printf '{"worktreeRoot":"../wts","launcher":"omp"}\n' > "$repo/.xwf/settings.json"
run "$repo" show
check "worktreeRoot in project is ignored and reported" "$out" 0 "$code" "worktreeRoot${tab}default${tab}" \
  "ignored${tab}project${tab}worktreeRoot" "launcher${tab}project${tab}omp"

new_repo
mkdir -p "$repo/.xwf"; printf 'not json\n' > "$repo/.xwf/settings.local.json"
run "$repo" set local launcher omp
check "set refuses a broken file" "$out" 2 "$code" "error=invalid-settings" "settings_file=$repo/.xwf/settings.local.json"
ok "broken file left as it was" grep -qxF 'not json' "$repo/.xwf/settings.local.json"

new_repo
wt="$(dirname "$repo")/wt"; git -C "$repo" worktree add -q -b other "$wt" main
run "$wt" set local launcher headless
check "local scope from a worktree writes to the main checkout" "$out" 0 "$code" "file=$repo/.xwf/settings.local.json"

# outside a repo only user scope works
base=$(mktemp -d); tmpdirs+=("$base")
export HOME="$base/home"; mkdir -p "$HOME"
export GIT_CEILING_DIRECTORIES="$base"
run "$base" set project launcher omp
check "project scope outside a repo" "$out" 2 "$code" "error=not-a-git-repo"
run "$base" set user launcher omp
check "user scope outside a repo" "$out" 0 "$code" "file=$HOME/.xwf/settings.json"
run "$base" show
check "show outside a repo" "$out" 0 "$code" "launcher${tab}user${tab}omp"
unset GIT_CEILING_DIRECTORIES

if [[ $failures -gt 0 ]]; then
  echo "$failures failure(s)"
  exit 1
fi
echo "all passed"
