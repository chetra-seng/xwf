#!/usr/bin/env bash
# Opt-in end-to-end install test (needs network and npx): installs the standalone
# skills with `npx skills` into a temp project and checks the Claude Code plugin.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
repo=$(cd "$here/.." && pwd)

if ! command -v npx >/dev/null 2>&1; then
  echo "SKIP install test (npx not installed)"
  exit 0
fi

standalone="xwf xwf-auto xwf-config xwf-feature xwf-finish xwf-init xwf-plan xwf-review xwf-run xwf-setup"
plugin="auto config feature finish init plan review run setup xwf"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
real_home=$HOME
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config"
export npm_config_cache="$real_home/.npm" # reuse the npm cache; nothing is written to the real HOME otherwise
export DISABLE_TELEMETRY=1 DO_NOT_TRACK=1
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$tmp/gitconfig"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
: > "$GIT_CONFIG_GLOBAL"
mkdir -p "$HOME" "$tmp/project"
failures=0

pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  [[ -n "${2:-}" ]] && sed 's/^/    /' <<<"$2"
  failures=$((failures + 1))
  return 0
}

# set_eq <want words> <got words>
set_eq() { [[ "$(tr ' ' '\n' <<<"$1" | sort)" == "$(tr ' ' '\n' <<<"$2" | sed '/^$/d' | sort)" ]]; }

strip_ansi() { sed -E $'s/\x1b\\[[0-9;?]*[A-Za-z]//g'; }

# --list shows exactly the standalone skills
cd "$tmp/project"
out=$(npx -y skills@latest add "$repo" --list 2>&1 | strip_ansi) || true
# skill names are the lines holding a single lowercase token (descriptions are sentences)
got=$(sed -E 's/^[^a-z0-9]*//; s/[[:space:]]+$//' <<<"$out" | grep -E '^[a-z0-9-]+$' | tr '\n' ' ') || true
if set_eq "$standalone" "$got"; then
  pass "skills --list shows exactly the standalone skills"
else
  fail "skills --list shows exactly the standalone skills (got: $got)" "$out"
fi

# install
if out=$(npx -y skills@latest add "$repo" --skill '*' -a claude-code -y 2>&1); then
  pass "skills add"
else
  fail "skills add" "$out"
fi

bad=""
for f in SKILL.md stages/run.md CORE.md scripts/resolve.sh; do
  [[ -f ".claude/skills/xwf-run/$f" ]] || bad+="missing .claude/skills/xwf-run/$f"$'\n'
done
for n in $standalone; do
  [[ -f ".claude/skills/$n/SKILL.md" ]] || bad+="missing .claude/skills/$n/SKILL.md"$'\n'
done
[[ -z "$bad" ]] && pass "installed files present" || fail "installed files present" "$bad"

# installed resolver runs inside a git repo
mkdir -p "$tmp/target"
git -C "$tmp/target" init -q -b main
git -C "$tmp/target" commit -q --allow-empty -m init
if out=$(cd "$tmp/target" && bash "$tmp/project/.claude/skills/xwf-run/scripts/resolve.sh" 2>&1) \
  && grep -q '^layout=' <<<"$out"; then
  pass "installed resolve.sh runs"
else
  fail "installed resolve.sh runs" "$out"
fi

# Claude Code plugin skills
if command -v claude >/dev/null 2>&1; then
  out=$(HOME=$real_home claude --plugin-dir "$repo" plugin details xwf 2>&1 | strip_ansi) || true
  got=$(sed -nE 's/^[[:space:]]*Skills \([0-9]+\)[[:space:]]+//p' <<<"$out" | tr -d ',') || true
  bad=""
  set_eq "$plugin" "$got" || bad="got: $got"
  [[ -z "$bad" ]] && pass "plugin details lists exactly the plugin skills" || fail "plugin details lists exactly the plugin skills ($bad)" "$out"
else
  echo "SKIP plugin details (claude not installed)"
fi

if [[ $failures -gt 0 ]]; then
  echo "$failures failure(s)"
  exit 1
fi
echo "all passed"
