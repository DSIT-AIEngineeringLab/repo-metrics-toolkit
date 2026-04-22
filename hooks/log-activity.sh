#!/bin/bash
set -euo pipefail
if [ "${DSIT_METRICS_DISABLE_HOOKS:-0}" = "1" ]; then exit 0; fi
mkdir -p .claude/metrics
INPUT=$(cat)
TOOL=$(echo "$INPUT" | grep -o '"tool_name":"[^"]*"' | sed 's/"tool_name":"//;s/"//' || true)
if [ -z "$TOOL" ]; then exit 0; fi
case "$TOOL" in Bash|Edit|Write) ;; *) exit 0 ;; esac
TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)
printf '{"timestamp":"%s","tool":"%s"}\n' "$TS" "$TOOL" >> .claude/metrics/activity.jsonl
exit 0
