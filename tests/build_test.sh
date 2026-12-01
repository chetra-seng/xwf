#!/usr/bin/env bash
# Checks the generated skills/ and standalone/ trees, core path references and manifests.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/.." && pwd)
cd "$root"
failures=0

pass() { echo "PASS $1"; }
fail() {
  echo "FAIL $1"
  [[ -n "${2:-}" ]] && sed 's/^/    /' <<<"$2"
  failures=$((failures + 1))
  return 0
}

# frontmatter_field <file> <key>: value of a top-level frontmatter key, quotes stripped
frontmatter_field() {
  awk -v k="$2" 'NR==1 && $0=="---" {fm=1; next} fm && $0=="---" {exit}
    fm && index($0, k ": ")==1 {v=substr($0, length(k)+3); gsub(/^"|"$/, "", v); print v; exit}' "$1"
}

# build is up to date
if out=$(bash scripts/build.sh --check 2>&1); then
  pass "build --check"
else
  fail "build --check" "$(head -n 60 <<<"$out")"
fi

# standalone skill names
bad=""
for d in standalone/*/; do
  d=${d%/}; dir=${d#standalone/}
  name=$(frontmatter_field "$d/SKILL.md" name)
  [[ "$name" == "$dir" && "$name" =~ ^[a-z0-9-]+$ ]] || bad+="$d: name '$name'"$'\n'
done
[[ -z "$bad" ]] && pass "standalone names match dirs" || fail "standalone names match dirs" "$bad"

# plugin skill names
bad=""
for d in skills/*/; do
  d=${d%/}; dir=${d#skills/}
  name=$(frontmatter_field "$d/SKILL.md" name)
  [[ "$name" == "$dir" && "$name" =~ ^[a-z0-9-]+$ && "$name" != xwf-* ]] || bad+="$d: name '$name'"$'\n'
  grep -qxF '  internal: true' "$d/SKILL.md" || bad+="$d: missing metadata.internal"$'\n'
done
[[ -z "$bad" ]] && pass "plugin names unprefixed and internal" || fail "plugin names unprefixed and internal" "$bad"

# every wrapper's stage file exists in core
bad=""
for f in skills/*/SKILL.md standalone/*/SKILL.md; do
  stage=$(grep -oE 'stages/[a-z0-9-]+\.md' "$f" | head -n1)
  if [[ -z "$stage" ]]; then
    bad+="$f: no stage"$'\n'
  elif [[ ! -f "core/$stage" ]]; then
    bad+="$f: core/$stage missing"$'\n'
  fi
done
[[ -z "$bad" ]] && pass "wrapper stage files exist" || fail "wrapper stage files exist" "$bad"

# every stages/ reference/ templates/ scripts/ path mentioned in core exists
bad=""
while IFS= read -r ref; do
  file=${ref%%:*}; path=${ref#*:}
  [[ -f "core/$path" ]] || bad+="$file: $path"$'\n'
done < <(find core -name '*.md' -print0 | sort -z \
  | xargs -0 grep -oE '(stages|reference|templates|scripts)/[A-Za-z0-9_.-]+\.(md|sh)' /dev/null | sort -u)
[[ -z "$bad" ]] && pass "core path references exist" || fail "core path references exist" "$bad"

# manifests parse
bad=""
for f in .claude-plugin/plugin.json .claude-plugin/marketplace.json .omp-plugin/marketplace.json skills.sh.json; do
  jq -e . "$f" >/dev/null 2>&1 || bad+="$f"$'\n'
done
[[ -z "$bad" ]] && pass "manifests parse" || fail "manifests parse" "$bad"

# omp catalog version matches the plugin version (release-please bumps both)
want=$(jq -r .version .claude-plugin/plugin.json)
got=$(jq -r '.plugins[] | select(.name == "xwf") | .version' .omp-plugin/marketplace.json)
[[ "$got" == "$want" ]] && pass "omp catalog version" || fail "omp catalog version ($got, plugin.json $want)"

# claude plugin validate
if command -v claude >/dev/null 2>&1; then
  if out=$(claude plugin validate . 2>&1); then
    pass "claude plugin validate"
  else
    fail "claude plugin validate" "$out"
  fi
elif [[ -n "${CI:-}" ]]; then
  fail "claude plugin validate (claude not installed in CI)"
else
  echo "SKIP claude plugin validate (claude not installed)"
fi

if [[ $failures -gt 0 ]]; then
  echo "$failures failure(s)"
  exit 1
fi
echo "all passed"
