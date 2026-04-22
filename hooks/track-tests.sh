#!/bin/bash
set -euo pipefail
if [ "${DSIT_METRICS_DISABLE_HOOKS:-0}" = "1" ]; then exit 0; fi
mkdir -p .claude/metrics
INPUT=$(cat)
CMD=$(echo "$INPUT" | grep -o '"command":"[^"]*"' | sed 's/"command":"//;s/"//' || true)
if [ -z "$CMD" ]; then exit 0; fi
case "$CMD" in *"npm test"*|*pytest*|*"go test"*|*"mvn test"*) ;; *) exit 0 ;; esac
TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)
printf '{"timestamp":"%s","command":"test"}\n' "$TS" >> .claude/metrics/tests.jsonl
exit 0
