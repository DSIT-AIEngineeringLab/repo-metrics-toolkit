#!/bin/bash
set -euo pipefail

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "ERROR: Not a git repository" >&2; exit 1; }

METRICS_DIR=".claude/metrics"
HISTORY_DIR="$METRICS_DIR/history"

if [ ! -d "$HISTORY_DIR" ]; then
  echo "TREND_AVAILABLE=0"
  exit 0
fi

CSV_FILES=$(find "$HISTORY_DIR" -maxdepth 1 -name 'weekly-*.csv' 2>/dev/null | sort || true)
FILE_COUNT=$(echo "$CSV_FILES" | grep -c . 2>/dev/null || true)
FILE_COUNT="${FILE_COUNT:-0}"

if [ "$FILE_COUNT" -lt 1 ]; then
  echo "TREND_AVAILABLE=0"
  exit 0
fi

echo "TREND_AVAILABLE=1"
echo "TREND_WEEKS=$FILE_COUNT"

# RFC 4180-aware CSV field extractor: handles double-quoted fields containing commas
csv_field() {
  local line="$1" target="$2"
  echo "$line" | awk -v col="$target" '
    {
      n=length($0); i=1; field=1
      while (i <= n && field < col) {
        c = substr($0,i,1)
        if (c == "\"") {
          i++
          while (i <= n && substr($0,i,1) != "\"") i++
          i++
        } else if (c == ",") {
          field++
          i++
        } else {
          i++
        }
      }
      val = ""
      inquote = 0
      while (i <= n) {
        c = substr($0,i,1)
        if (!inquote && c == ",") break
        if (c == "\"") { inquote = !inquote; i++; continue }
        val = val c
        i++
      }
      print val
    }'
}

# Validate header of first CSV to catch schema drift
FIRST_CSV=$(echo "$CSV_FILES" | head -1)
if [ -n "$FIRST_CSV" ]; then
  HEADER=$(head -1 "$FIRST_CSV" 2>/dev/null || true)
  H4=$(echo "$HEADER" | awk -F',' '{print $4}')
  H6=$(echo "$HEADER" | awk -F',' '{print $6}')
  H9=$(echo "$HEADER" | awk -F',' '{print $9}')
  if [ "$H4" != "commits" ] || [ "$H6" != "lines_added" ] || [ "$H9" != "contributors" ]; then
    echo "WARNING: CSV header schema mismatch — expected commits at col 4, lines_added at col 6, contributors at col 9" >&2
    echo "WARNING: Got '$H4' at col 4, '$H6' at col 6, '$H9' at col 9" >&2
  fi
fi

COMMITS_SERIES=""
LINES_SERIES=""
CONTRIBS_SERIES=""
while IFS= read -r csvfile; do
  [ -z "$csvfile" ] && continue
  DATA=$(tail -1 "$csvfile" 2>/dev/null || true)
  [ -z "$DATA" ] && continue

  C=$(csv_field "$DATA" 4)
  L=$(csv_field "$DATA" 6)
  B=$(csv_field "$DATA" 9)

  C=${C:-0}; L=${L:-0}; B=${B:-0}

  COMMITS_SERIES="${COMMITS_SERIES}${COMMITS_SERIES:+ }$C"
  LINES_SERIES="${LINES_SERIES}${LINES_SERIES:+ }$L"
  CONTRIBS_SERIES="${CONTRIBS_SERIES}${CONTRIBS_SERIES:+ }$B"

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
  local -a vals
  read -ra vals <<< "$series"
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
  local -a vals
  read -ra vals <<< "$series"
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
