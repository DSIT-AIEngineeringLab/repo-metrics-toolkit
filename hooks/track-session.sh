#!/bin/bash
set -euo pipefail
if [ "${DSIT_METRICS_DISABLE_HOOKS:-0}" = "1" ]; then exit 0; fi
mkdir -p .claude/metrics
INPUT=$(cat)
EVENT=$(echo "$INPUT" | grep -o '"hook_event_name":"[^"]*"' | sed 's/"hook_event_name":"//;s/"//' || true)
TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)
case "$EVENT" in
  SessionStart) printf '{"timestamp":"%s","event":"start"}\n' "$TS" >> .claude/metrics/sessions.jsonl ;;
  SessionEnd) printf '{"timestamp":"%s","event":"end"}\n' "$TS" >> .claude/metrics/sessions.jsonl ;;
esac
exit 0
