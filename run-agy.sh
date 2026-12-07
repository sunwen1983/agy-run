#!/usr/bin/env bash
# run-agy.sh — human-owned runner for Antigravity headless coding runs.
#
# Shape (Dec 7, 2026 decision): Mila writes the task brief, this script
# invokes `agy -p`. Mila never calls `agy` directly as a tool; she only
# verifies the result afterwards (re-runs tests, reads the diff) and
# merges. This script never merges, pushes, or tags.
#
# Usage:
#   run-agy.sh <brief.md> [workdir] [model]
#
#   brief.md   Task brief in the template (see brief-template.md).
#   workdir    Repo checkout to work in — normally a git worktree on its
#              own branch (one worktree per task; never the shared clone).
#              Defaults to the current directory.
#   model      Antigravity model slug. Default: gemini-4-neon-high.
#              Orchestrator is the alternative daily driver; Claude models
#              are one-shot review only, never the daily driver.
#
# Exit status: 0 only when agy reports SUCCESS *and* the structured
# report says zero failed tests. Anything else is a failure the
# orchestrator must look at — exit 0 from agy alone means nothing
# (soft-denied tools also exit 0).
set -euo pipefail

BRIEF="${1:?usage: run-agy.sh <brief.md> [workdir] [model]}"
WORKDIR="${2:-$PWD}"
MODEL="${3:-gemini-4-neon-high}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCHEMA="$SCRIPT_DIR/report-schema.json"
LOG_DIR="$SCRIPT_DIR/runs"
mkdir -p "$LOG_DIR"
RUN_ID="$(date +%Y%m%d-%H%M%S)-$(basename "$BRIEF" .md)"
LOG_FILE="$LOG_DIR/$RUN_ID.json"

export PATH="$HOME/.local/bin:$PATH"
command -v agy >/dev/null || { echo "agy not found on PATH" >&2; exit 1; }
command -v jq >/dev/null || { echo "jq not found on PATH" >&2; exit 1; }
[ -f "$BRIEF" ] || { echo "brief not found: $BRIEF" >&2; exit 1; }
[ -f "$SCHEMA" ] || { echo "schema not found: $SCHEMA" >&2; exit 1; }

cd "$WORKDIR" || exit 1
echo "brief:   $BRIEF"
echo "workdir: $WORKDIR"
echo "model:   $MODEL"
echo "log:     $LOG_FILE"

# NOTE: all flags go BEFORE -p (-p consumes the next token as the prompt).
# --dangerously-skip-permissions: required on this VM. --mode auto is
# unavailable here (AppArmor restricts unprivileged user namespaces),
# so headless falls back to default mode where every shell command
# needs approval it cannot ask for — the first Bash call is auto-denied
# and the run produces zero output (verified 2026-12-07: denied_actions
# [{"action":"command","display_name":"Bash"}], 11,284 tokens burned
# for nothing). Scoped permissions.allow in settings.json does not
# cover the agent's shell use, so the sledgehammer is the only working
# option on this VM. It is limited to repo-local coding runs driven by
# a scoped brief, and this script never merges/pushes/tags.
result="$(agy --dangerously-skip-permissions --model "$MODEL" \
  --add-dir "$WORKDIR" \
  --output-format json --json-schema "$SCHEMA" \
  --print-timeout 20m \
  -p "$(cat "$BRIEF")")"
echo "$result" > "$LOG_FILE"

status="$(echo "$result" | jq -r '.status')"
failed="$(echo "$result" | jq -r '.structured_output.tests_run.failed // -1')"
echo "status:  $status"
echo "tests failed: $failed"
echo "$result" | jq -r '.structured_output.summary // .response' | head -20

if [ "$status" != "SUCCESS" ] || [ "$failed" != "0" ]; then
  echo "GATE FAILED (status=$status failed=$failed) — see $LOG_FILE" >&2
  exit 1
fi
echo "GATE PASSED"
git status --short
git diff --stat
