#!/bin/bash
set -eu

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "ERROR: Not a git repository" >&2; exit 1; }

SINCE="${1:-}"

if [ -n "$SINCE" ]; then
  COMMITS=$(git log --no-merges --since="$SINCE" --oneline 2>/dev/null | wc -l | tr -d ' ' || echo 0)
  PRS=$(git log --merges --since="$SINCE" --oneline 2>/dev/null | wc -l | tr -d ' ' || echo 0)

  STATS=$(git log --since="$SINCE" --numstat --format="" 2>/dev/null | \
    awk '{if($1!="-") added+=$1; if($2!="-") removed+=$2} END {printf "%d|%d", added+0, removed+0}' || echo "0|0")
  LINES_ADDED=$(echo "$STATS" | cut -d'|' -f1)
  LINES_REMOVED=$(echo "$STATS" | cut -d'|' -f2)

  CONTRIBUTORS=$(git log --since="$SINCE" --format='%ae' 2>/dev/null | sort -u | wc -l | tr -d ' ' || echo 0)
  FILES_CHANGED=$(git log --since="$SINCE" --name-only --format="" 2>/dev/null | sort -u | wc -l | tr -d ' ' || echo 0)
else
  COMMITS=$(git log --no-merges --oneline 2>/dev/null | wc -l | tr -d ' ' || echo 0)
  PRS=$(git log --merges --oneline 2>/dev/null | wc -l | tr -d ' ' || echo 0)

  STATS=$(git log --numstat --format="" 2>/dev/null | \
    awk '{if($1!="-") added+=$1; if($2!="-") removed+=$2} END {printf "%d|%d", added+0, removed+0}' || echo "0|0")
  LINES_ADDED=$(echo "$STATS" | cut -d'|' -f1)
  LINES_REMOVED=$(echo "$STATS" | cut -d'|' -f2)

  CONTRIBUTORS=$(git log --format='%ae' 2>/dev/null | sort -u | wc -l | tr -d ' ' || echo 0)
  FILES_CHANGED=$(git ls-files 2>/dev/null | wc -l | tr -d ' ' || echo 0)
fi

TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)

echo "TIMESTAMP=\"$TIMESTAMP\""
echo "COMMITS=${COMMITS:-0}"
echo "PRS=${PRS:-0}"
echo "LINES_ADDED=${LINES_ADDED:-0}"
echo "LINES_REMOVED=${LINES_REMOVED:-0}"
echo "CONTRIBUTORS=${CONTRIBUTORS:-0}"
echo "FILES_CHANGED=${FILES_CHANGED:-0}"
