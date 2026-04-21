#!/bin/bash
set -euo pipefail

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "ERROR: Not a git repository" >&2; exit 1; }

METRICS_DIR=".claude/metrics"
HISTORY_DIR="$METRICS_DIR/history"

if [ ! -d "$HISTORY_DIR" ]; then
  echo "TREND_AVAILABLE=0"
  exit 0
fi

CSV_FILES=$(ls "$HISTORY_DIR"/weekly-*.csv 2>/dev/null | sort || true)
FILE_COUNT=$(echo "$CSV_FILES" | grep -c . 2>/dev/null || echo 0)

if [ "$FILE_COUNT" -lt 1 ]; then
  echo "TREND_AVAILABLE=0"
  exit 0
fi

echo "TREND_AVAILABLE=1"
echo "TREND_WEEKS=$FILE_COUNT"

COMMITS_SERIES=""
LINES_SERIES=""
CONTRIBS_SERIES=""
PREV_COMMITS=""
PREV_LINES=""
PREV_CONTRIBS=""

while IFS= read -r csvfile; do
  [ -z "$csvfile" ] && continue
  DATA=$(tail -1 "$csvfile" 2>/dev/null || true)
  [ -z "$DATA" ] && continue

  C=$(echo "$DATA" | awk -F',' '{print $3}')
  L=$(echo "$DATA" | awk -F',' '{print $5}')
  B=$(echo "$DATA" | awk -F',' '{print $8}')

  C=${C:-0}; L=${L:-0}; B=${B:-0}

  COMMITS_SERIES="${COMMITS_SERIES}${COMMITS_SERIES:+ }$C"
  LINES_SERIES="${LINES_SERIES}${LINES_SERIES:+ }$L"
  CONTRIBS_SERIES="${CONTRIBS_SERIES}${CONTRIBS_SERIES:+ }$B"

  PREV_COMMITS="$C"
  PREV_LINES="$L"
  PREV_CONTRIBS="$B"
done <<< "$CSV_FILES"

sparkline() {
  local series="$1"
  local blocks=("_" "▁" "▂" "▃" "▄" "▅" "▆" "▇" "█")
  local max=0
  local result=""

  for val in $series; do
    val=${val:-0}
    if [ "$val" -gt "$max" ] 2>/dev/null; then max=$val; fi
  done

  if [ "$max" -eq 0 ]; then
    for val in $series; do result="${result}▁"; done
    echo "$result"
    return
  fi

  for val in $series; do
    val=${val:-0}
    local idx=$(( (val * 8) / max ))
    if [ "$idx" -gt 8 ]; then idx=8; fi
    result="${result}${blocks[$idx]}"
  done
  echo "$result"
}

direction() {
  local series="$1"
  local vals=($series)
  local count=${#vals[@]}
  if [ "$count" -lt 2 ]; then echo "flat"; return; fi
  local last=${vals[$((count-1))]}
  local prev=${vals[$((count-2))]}
  if [ "$last" -gt "$prev" ]; then echo "up"
  elif [ "$last" -lt "$prev" ]; then echo "down"
  else echo "flat"; fi
}

change() {
  local series="$1"
  local vals=($series)
  local count=${#vals[@]}
  if [ "$count" -lt 2 ]; then echo "0"; return; fi
  local last=${vals[$((count-1))]}
  local prev=${vals[$((count-2))]}
  echo "$((last - prev))"
}

echo "TREND_COMMITS_SPARK=\"$(sparkline "$COMMITS_SERIES")\""
echo "TREND_COMMITS_DIRECTION=$(direction "$COMMITS_SERIES")"
echo "TREND_COMMITS_CHANGE=$(change "$COMMITS_SERIES")"

echo "TREND_LINES_SPARK=\"$(sparkline "$LINES_SERIES")\""
echo "TREND_LINES_DIRECTION=$(direction "$LINES_SERIES")"
echo "TREND_LINES_CHANGE=$(change "$LINES_SERIES")"

echo "TREND_CONTRIBS_SPARK=\"$(sparkline "$CONTRIBS_SERIES")\""
echo "TREND_CONTRIBS_DIRECTION=$(direction "$CONTRIBS_SERIES")"
echo "TREND_CONTRIBS_CHANGE=$(change "$CONTRIBS_SERIES")"
