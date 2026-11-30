#!/usr/bin/env bash
# Run every command marked `yes` in the Gate column of the spec's Commands table, in
# order, and write the gate log that verify-feature.sh checks.
# Usage: run-gate.sh <spec-path> <gate-log>
# Log: first line `head=<sha>`, then each command's output, last line `exit=<code>`
# (0 only when every gate command exited 0). All commands run even after a failure, so
# one run shows every red.
set -uo pipefail

if [ $# -ne 2 ]; then
  echo "usage: $0 <spec-path> <gate-log>" >&2
  exit 2
fi

spec=$1
log=$2
mkdir -p "$(dirname "$log")"

commands=$(awk '
  /^## Commands/ { inside = 1; next }
  inside && /^## / { exit }
  inside && /^\|/ {
    line = $0; gsub(/\\\|/, "\001", line)
    n = split(line, cell, "|")
    if (n < 5) next
    gate = cell[4]; gsub(/^[ \t]+|[ \t]+$/, "", gate)
    if (tolower(gate) != "yes") next
    cmd = cell[3]; gsub(/^[ \t]+|[ \t]+$/, "", cmd); gsub(/^`|`$/, "", cmd); gsub(/\001/, "|", cmd)
    if (cmd != "") print cmd
  }' "$spec")

if [ -z "$commands" ]; then
  echo "head=$(git rev-parse HEAD)" > "$log"
  echo "no Gate=yes rows in the Commands table of $spec" >> "$log"
  echo "exit=2" >> "$log"
  echo "FAIL: no gate commands in $spec" >&2
  exit 2
fi

echo "head=$(git rev-parse HEAD)" > "$log"
status=0
while IFS= read -r cmd; do
  echo "=== $cmd" | tee -a "$log"
  bash -c "$cmd" >> "$log" 2>&1 < /dev/null
  rc=$?
  echo "=== exit $rc: $cmd" | tee -a "$log"
  [ "$rc" -ne 0 ] && status=1
done <<<"$commands"
echo "exit=$status" >> "$log"
exit "$status"
