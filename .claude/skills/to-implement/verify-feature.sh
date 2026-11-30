#!/usr/bin/env bash
# Verify one spec feature on the run branch.
# Usage: verify-feature.sh <spec-path> <slug> <feature-number> <start-ref> <gate-log> [end-ref]
# Checks, for commits <start-ref>..<end-ref>:
#   - the first commit is the feature's red commit, and there is exactly one
#   - every commit carries a `Spec: <slug> F<n>...` trailer line
#   - test files from the red commit are changed only by red / red-fix commits
#   - every changed file is in the feature's File map or task Files lines (or is the spec)
#   - every task of the feature is ticked in the spec, and the Commands table is unchanged
#   - the tree is clean, and the gate log was run on <end-ref> and ends in exit=0
#     (gate log: first line `head=<sha>`, last line `exit=<code>`)
set -euo pipefail

if [ $# -lt 5 ] || [ $# -gt 6 ]; then
  echo "usage: $0 <spec-path> <slug> <feature-number> <start-ref> <gate-log> [end-ref]" >&2
  exit 2
fi

spec=$1
slug=$2
n=$3
start_ref=$4
gate_log=$5
end_ref=${6:-HEAD}
failed=0
fail() { echo "FAIL $*"; failed=1; }

trailer_re="^Spec: ${slug} F${n}( |\.|$)"
red_re="^Spec: ${slug} F${n} red$"
red_fix_re="^Spec: ${slug} F${n} (red|red-fix)$"
test_re='(^|/)(tests?|__tests__|e2e)/|(^|/)test_[^/]*$|_test\.[a-z]+$|\.(test|spec)\.[a-z]+$'

commits=$(git rev-list --reverse "$start_ref".."$end_ref")
if [ -z "$commits" ]; then
  fail "commits: none since $start_ref"
  exit 1
fi

first=$(echo "$commits" | head -n 1)
red_count=0
for c in $commits; do
  body=$(git log -1 --format=%B "$c")
  if ! grep -Eq "$trailer_re" <<<"$body"; then
    fail "trailer: $(git log -1 --format='%h %s' "$c") has no 'Spec: $slug F$n' line"
  fi
  if grep -Eq "$red_re" <<<"$body"; then
    red_count=$((red_count + 1))
  fi
done
if [ "$red_count" -ne 1 ]; then
  fail "red: expected exactly 1 'Spec: $slug F$n red' commit, found $red_count"
fi
if ! git log -1 --format=%B "$first" | grep -Eq "$red_re"; then
  fail "red: first commit $(git rev-parse --short "$first") is not the red commit"
fi

locked=$(git diff-tree --no-commit-id --name-only -r "$first" | grep -E "$test_re" || true)
if [ -n "$locked" ]; then
  for c in $commits; do
    git log -1 --format=%B "$c" | grep -Eq "$red_fix_re" && continue
    touched=$(git diff-tree --no-commit-id --name-only -r "$c" | grep -Fxf <(echo "$locked") || true)
    if [ -n "$touched" ]; then
      fail "locked tests: $(git log -1 --format='%h %s' "$c") edits red tests:"
      echo "$touched"
    fi
  done
fi

spec_text=$(git show "$end_ref:$spec")
section=$(awk -v f="F${n}" '
  /^## - \[[ x]\] F[0-9]+:/ { insec = (index($0, "] " f ":") > 0); next }
  /^## / { insec = 0 }
  insec' <<<"$spec_text")
if [ -z "$section" ]; then
  fail "spec: no section '## - [ ] F$n:' in $spec at $end_ref"
fi

allowed=$( {
  echo "$spec"
  grep -E '^\| `' <<<"$section" | sed -E 's/^\| `([^`]+)`.*/\1/' || true
  grep -E '^\*\*Files:\*\*' <<<"$section" | grep -oE '`[^`]+`' | tr -d '`' || true
} | sort -u)
outside=$(git diff --name-only "$start_ref".."$end_ref" | awk '
  NR == FNR { if ($0 != "") allowed[++k] = $0; next }
  {
    for (i = 1; i <= k; i++) {
      a = allowed[i]
      if ($0 == a || (substr(a, length(a)) == "/" && index($0, a) == 1)) next
    }
    print
  }' <(echo "$allowed") -)
if [ -n "$outside" ]; then
  fail "scope: files changed outside the File map / task Files of F$n:"
  echo "$outside"
fi

unticked=$(grep -E "^#### - \[ \] F${n}\.T[0-9]+:" <<<"$section" || true)
if [ -n "$unticked" ]; then
  fail "tasks: unticked in spec:"
  echo "$unticked"
fi

commands_at() {
  git show "$1:$spec" 2>/dev/null | awk '/^## Commands/ { s = 1; next } s && /^## / { exit } s'
}
if [ "$(commands_at "$start_ref")" != "$(commands_at "$end_ref")" ]; then
  fail "commands: the spec's Commands table changed during F$n; only the user may change it"
fi

if [ "$end_ref" = HEAD ] && [ -n "$(git status --porcelain)" ]; then
  fail "tree: uncommitted changes remain"
  git status --short
fi

if [ ! -f "$gate_log" ]; then
  fail "gate: no gate log at $gate_log"
else
  if ! tail -n 1 "$gate_log" | grep -qx "exit=0"; then
    fail "gate: last line is '$(tail -n 1 "$gate_log")', expected exit=0"
  fi
  gate_head=$(head -n 1 "$gate_log" | sed -n 's/^head=//p')
  if [ "$gate_head" != "$(git rev-parse "$end_ref")" ]; then
    fail "gate: log was run on '${gate_head:-unknown}', not on $(git rev-parse --short "$end_ref"); rerun the full check"
  fi
fi

if [ "$failed" -eq 0 ]; then
  echo "PASS F$n $(git rev-parse --short "$end_ref")"
fi
exit "$failed"
