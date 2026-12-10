#!/usr/bin/env bash
# Read and write xwf settings. Three JSON files, highest precedence first:
#   local    <main checkout>/.xwf/settings.local.json   you, this repo; hidden from git via info/exclude
#   project  <main checkout>/.xwf/settings.json         everyone in this repo; committed
#   user     ~/.xwf/settings.json                       you, every repo
# Repo files are read from the main checkout, so every worktree sees the same values.
# Usage:
#   settings.sh show                       one line per key: <key> TAB <scope> TAB <value>
#   settings.sh path <scope>               the file for a scope
#   settings.sh set <scope> <key> <value>
#   settings.sh unset <scope> <key>
set -euo pipefail

if ! command -v jq >/dev/null 2>&1; then
  echo "error=jq-missing"
  exit 2
fi

keys=(launcher choreModel lowModel midModel highModel tuios autoPr worktreeRoot baseBranch branchPrefix)
defaults='{"launcher":"auto","choreModel":"haiku","lowModel":"haiku","midModel":"sonnet","highModel":"opus","tuios":"auto","autoPr":false,"worktreeRoot":"","baseBranch":"","branchPrefix":"xwf/"}'

main_root=""
if git rev-parse --show-toplevel >/dev/null 2>&1; then
  main_root=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
fi

file_for() {
  case "$1" in
    user) printf '%s/.xwf/settings.json' "$HOME" ;;
    project) [[ -n "$main_root" ]] && printf '%s/.xwf/settings.json' "$main_root" ;;
    local) [[ -n "$main_root" ]] && printf '%s/.xwf/settings.local.json' "$main_root" ;;
  esac
  return 0
}

# Prints the file's JSON object, or {} when the file is absent. Callers validate first.
load() { if [[ -n "$1" && -f "$1" ]]; then cat "$1"; else echo '{}'; fi; }

# Stops with error=invalid-settings when a settings file is not a JSON object.
validate() {
  local f
  for f in "$@"; do
    if [[ -n "$f" && -f "$f" ]] && ! jq -e 'type == "object"' "$f" >/dev/null 2>&1; then
      printf 'error=invalid-settings\nsettings_file=%s\n' "$f"
      exit 2
    fi
  done
}

# Maps user input (any case, optional "xwf." prefix) to a key name, or fails.
canonical_key() {
  local k want
  k=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')
  k=${k#xwf.}
  for want in "${keys[@]}" setupVersion; do
    if [[ "$k" == "$(printf '%s' "$want" | tr '[:upper:]' '[:lower:]')" ]]; then
      printf '%s' "$want"
      return 0
    fi
  done
  return 1
}

scope_file() {
  local scope=$1 f
  if [[ ! "$scope" =~ ^(user|project|local)$ ]]; then
    echo "error=invalid-scope"
    exit 2
  fi
  f=$(file_for "$scope")
  if [[ -z "$f" ]]; then
    echo "error=not-a-git-repo"
    exit 2
  fi
  printf '%s' "$f"
}

# Writes the jq filter result over the file, creating .xwf/ when needed.
rewrite() {
  local f=$1 tmp
  shift
  mkdir -p "$(dirname "$f")"
  tmp=$(mktemp "$f.XXXXXX")
  load "$f" | jq "$@" > "$tmp"
  mv "$tmp" "$f"
}

# The local file stays out of git: info/exclude is shared by all worktrees.
exclude_local() {
  local exclude line='/.xwf/settings.local.json'
  exclude=$(git -C "$main_root" rev-parse --path-format=absolute --git-path info/exclude)
  mkdir -p "$(dirname "$exclude")"
  touch "$exclude"
  if ! grep -qxF -- "$line" "$exclude"; then
    if [[ -s "$exclude" && -n "$(tail -c1 "$exclude")" ]]; then
      printf '\n' >> "$exclude"
    fi
    printf '%s\n' "$line" >> "$exclude"
  fi
}

cmd=${1:-}
case "$cmd" in
  show)
    user=$(file_for user) project=$(file_for project) loc=$(file_for local)
    validate "$user" "$project" "$loc"
    # worktreeRoot is a path on each person's machine: never read from the committed project file.
    jq -rn --argjson d "$defaults" --argjson u "$(load "$user")" --argjson p "$(load "$project")" \
      --argjson l "$(load "$loc")" '
      def pick($k):
        if ($l | has($k)) then ["local", $l[$k]]
        elif $k != "worktreeRoot" and ($p | has($k)) then ["project", $p[$k]]
        elif ($u | has($k)) then ["user", $u[$k]]
        else ["default", $d[$k]] end;
      ($d | keys_unsorted[] | . as $k | pick($k) | [$k, .[0], (.[1] | tostring)] | join("\t")),
      (if ($p | has("worktreeRoot")) then "ignored\tproject\tworktreeRoot" else empty end),
      "setupVersion\tuser\t\($u.setupVersion // "" | tostring)"'
    ;;
  path)
    scope_file "${2:-}"
    echo
    ;;
  set | unset)
    scope=${2:-}
    f=$(scope_file "$scope") || { printf '%s\n' "$f"; exit 2; }
    if ! key=$(canonical_key "${3:-}"); then
      echo "error=invalid-key"
      exit 2
    fi
    if [[ "$key" == setupVersion && "$scope" != user ]] || [[ "$key" == worktreeRoot && "$scope" == project ]]; then
      echo "error=key-not-allowed-in-scope"
      exit 2
    fi
    validate "$f"
    if [[ "$cmd" == unset ]]; then
      [[ -f "$f" ]] && rewrite "$f" --arg k "$key" 'del(.[$k])'
      printf 'file=%s\n' "$f"
      exit 0
    fi
    if [[ $# -ne 4 || -z "$4" || "$4" == *$'\n'* ]]; then
      echo "error=invalid-value"
      exit 2
    fi
    value=$4
    case "$key" in
      launcher)
        [[ "$value" =~ ^(auto|omp|headless)$ ]] || { echo "error=invalid-launcher"; exit 2; } ;;
      choreModel | lowModel | midModel | highModel)
        # <model>[:<effort>]: no whitespace, and a colon needs text on both sides.
        [[ ! "$value" =~ [[:space:]] && "$value" != :* && "$value" != *: ]] || { echo "error=invalid-model"; exit 2; } ;;
      tuios)
        [[ "$value" =~ ^(auto|off)$ ]] || { echo "error=invalid-tuios"; exit 2; } ;;
      autoPr)
        [[ "$value" =~ ^(true|false)$ ]] || { echo "error=invalid-auto-pr"; exit 2; }
        # Auto PR opens pull requests with the GitHub CLI.
        if [[ "$value" == true ]] && ! command -v gh >/dev/null 2>&1; then
          echo "error=gh-missing"
          exit 2
        fi
        ;;
      baseBranch)
        if ! git check-ref-format --branch "$value" >/dev/null 2>&1 || [[ "$value" == xwf/* || "$value" == xwf-task/* ]]; then
          echo "error=invalid-base-branch"
          exit 2
        fi
        ;;
      branchPrefix)
        # Ends with "/" so the slug is the branch's last path component; xwf-task/ is for task branches.
        if [[ "$value" != */ ]] || ! git check-ref-format --branch "${value}x" >/dev/null 2>&1 || [[ "$value" == xwf-task/* ]]; then
          echo "error=invalid-branch-prefix"
          exit 2
        fi
        ;;
      setupVersion)
        [[ "$value" =~ ^[0-9]+$ ]] || { echo "error=invalid-value"; exit 2; } ;;
    esac
    if [[ "$key" == setupVersion || "$key" == autoPr ]]; then
      rewrite "$f" --arg k "$key" --argjson v "$value" '.[$k] = $v'
    else
      rewrite "$f" --arg k "$key" --arg v "$value" '.[$k] = $v'
    fi
    [[ "$scope" == local ]] && exclude_local
    printf 'file=%s\n' "$f"
    ;;
  *)
    echo "usage: settings.sh show | path <scope> | set <scope> <key> <value> | unset <scope> <key>" >&2
    exit 2
    ;;
esac
