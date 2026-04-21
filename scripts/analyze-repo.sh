#!/bin/bash
set -eu

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "ERROR: Not a git repository" >&2; exit 1; }

SINCE="${1:-}"
SINCE_FLAG=""
if [ -n "$SINCE" ]; then
  SINCE_FLAG="--since=$SINCE"
fi

# --- Core metrics ---

if [ -n "$SINCE" ]; then
  COMMITS=$(git log --no-merges $SINCE_FLAG --oneline 2>/dev/null | wc -l | tr -d ' ' || echo 0)
  PRS=$(git log --merges $SINCE_FLAG --oneline 2>/dev/null | wc -l | tr -d ' ' || echo 0)
  STATS=$(git log $SINCE_FLAG --numstat --format="" 2>/dev/null | \
    awk '{if($1!="-") added+=$1; if($2!="-") removed+=$2} END {printf "%d|%d", added+0, removed+0}' || echo "0|0")
  LINES_ADDED=$(echo "$STATS" | cut -d'|' -f1)
  LINES_REMOVED=$(echo "$STATS" | cut -d'|' -f2)
  CONTRIBUTORS=$(git log $SINCE_FLAG --format='%ae' 2>/dev/null | sort -u | wc -l | tr -d ' ' || echo 0)
  FILES_CHANGED=$(git log $SINCE_FLAG --name-only --format="" 2>/dev/null | sort -u | wc -l | tr -d ' ' || echo 0)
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

# --- Commit size distribution ---

COMMIT_SIZES=$(git log --no-merges $SINCE_FLAG --shortstat --format="" 2>/dev/null | \
  awk '/files? changed/ {
    ins=0; del=0
    for(i=1;i<=NF;i++) {
      if($(i+1) ~ /insertion/) ins=$(i)
      if($(i+1) ~ /deletion/) del=$(i)
    }
    total=ins+del
    if (total<=10) small++
    else if (total<=100) medium++
    else large++
  } END {printf "%d|%d|%d", small+0, medium+0, large+0}' || echo "0|0|0")
COMMITS_SMALL=$(echo "$COMMIT_SIZES" | cut -d'|' -f1)
COMMITS_MEDIUM=$(echo "$COMMIT_SIZES" | cut -d'|' -f2)
COMMITS_LARGE=$(echo "$COMMIT_SIZES" | cut -d'|' -f3)

if [ "${COMMITS:-0}" -gt 0 ]; then
  MEDIAN_COMMIT_SIZE=$(git log --no-merges $SINCE_FLAG --shortstat --format="" 2>/dev/null | \
    awk '/files? changed/ {
      ins=0; del=0
      for(i=1;i<=NF;i++) {
        if($(i+1) ~ /insertion/) ins=$(i)
        if($(i+1) ~ /deletion/) del=$(i)
      }
      print ins+del
    }' | sort -n | awk '{a[NR]=$1} END {if(NR%2==1) print a[(NR+1)/2]; else print int((a[NR/2]+a[NR/2+1])/2)}' || echo 0)
else
  MEDIAN_COMMIT_SIZE=0
fi

# --- Commit frequency pattern (day of week) ---

FREQ_PATTERN=$(git log --no-merges $SINCE_FLAG --format='%ad' --date=format:'%u' 2>/dev/null | \
  sort | uniq -c | sort -k2 -n | \
  awk '{days[$2]=$1} END {
    for(i=1;i<=7;i++) printf "%d%s", days[i]+0, (i<7?"|":"")
  }' || echo "0|0|0|0|0|0|0")
BUSIEST_DAY=$(echo "$FREQ_PATTERN" | tr '|' '\n' | \
  awk '{a[NR]=$1} END {max=0; day=1; for(i=1;i<=NR;i++) if(a[i]>max){max=a[i];day=i} print day}' || echo 1)
DAY_NAMES="Mon|Tue|Wed|Thu|Fri|Sat|Sun"
BUSIEST_DAY_NAME=$(echo "$DAY_NAMES" | cut -d'|' -f"$BUSIEST_DAY")

# --- Time between commits (avg hours) ---

if [ "${COMMITS:-0}" -gt 1 ]; then
  AVG_HOURS_BETWEEN=$(git log --no-merges $SINCE_FLAG --format='%at' 2>/dev/null | sort -n | \
    awk 'NR>1 {sum+=($1-prev); count++} {prev=$1} END {if(count>0) printf "%.1f", sum/count/3600; else print "0"}' || echo 0)
else
  AVG_HOURS_BETWEEN=0
fi

# --- First-time contributors (weekly mode only) ---

if [ -n "$SINCE" ]; then
  ALL_TIME_AUTHORS=$(git log --format='%ae' 2>/dev/null | sort -u)
  PERIOD_AUTHORS=$(git log $SINCE_FLAG --format='%ae' 2>/dev/null | sort -u)
  BEFORE_AUTHORS=$(git log --until="$SINCE" --format='%ae' 2>/dev/null | sort -u)
  if [ -n "$PERIOD_AUTHORS" ] && [ -n "$BEFORE_AUTHORS" ]; then
    FIRST_TIME_CONTRIBUTORS=$(comm -23 <(echo "$PERIOD_AUTHORS") <(echo "$BEFORE_AUTHORS") | wc -l | tr -d ' ' || echo 0)
  elif [ -n "$PERIOD_AUTHORS" ]; then
    FIRST_TIME_CONTRIBUTORS=$(echo "$PERIOD_AUTHORS" | wc -l | tr -d ' ' || echo 0)
  else
    FIRST_TIME_CONTRIBUTORS=0
  fi
else
  FIRST_TIME_CONTRIBUTORS=0
fi

# --- File type breakdown (top 5 extensions) ---

if [ -n "$SINCE" ]; then
  FILE_TYPES=$(git log $SINCE_FLAG --name-only --format="" 2>/dev/null | sort -u | \
    awk -F. 'NF>1 {ext=$NF; counts[ext]++} NF==1 {counts["(none)"]++}
    END {for(e in counts) print counts[e], e}' | sort -rn | head -5 | \
    awk '{printf "%s:%d%s", $2, $1, (NR<5?"|":"")}' || echo "")
else
  FILE_TYPES=$(git ls-files 2>/dev/null | \
    awk -F. 'NF>1 {ext=$NF; counts[ext]++} NF==1 {counts["(none)"]++}
    END {for(e in counts) print counts[e], e}' | sort -rn | head -5 | \
    awk '{printf "%s:%d%s", $2, $1, (NR<5?"|":"")}' || echo "")
fi

# --- Branch count and newest 3 branches ---

BRANCH_COUNT=$(git branch -r 2>/dev/null | grep -v HEAD | wc -l | tr -d ' ' || echo 0)
LOCAL_BRANCH_COUNT=$(git branch 2>/dev/null | wc -l | tr -d ' ' || echo 0)
NEWEST_BRANCHES=$(git branch -a --sort=-committerdate --format='%(refname:short)' 2>/dev/null | head -3 | tr '\n' '|' | sed 's/|$//' || echo "")

# --- Tag/release frequency ---

TOTAL_TAGS=$(git tag 2>/dev/null | wc -l | tr -d ' ' || echo 0)
if [ -n "$SINCE" ]; then
  RECENT_TAGS=$(git tag --sort=-creatordate --format='%(creatordate:unix)' 2>/dev/null | \
    awk -v cutoff="$(git log -1 $SINCE_FLAG --format='%at' 2>/dev/null || echo 0)" \
    '$1 >= cutoff {count++} END {print count+0}' || echo 0)
else
  RECENT_TAGS="$TOTAL_TAGS"
fi

# --- Merge conflict indicators ---

if [ -n "$SINCE" ]; then
  MERGE_COMMITS_WITH_CHANGES=$(git log --merges $SINCE_FLAG --shortstat --format="" 2>/dev/null | \
    grep -c "files\? changed" || echo 0)
else
  MERGE_COMMITS_WITH_CHANGES=$(git log --merges --shortstat --format="" 2>/dev/null | \
    grep -c "files\? changed" || echo 0)
fi
if [ "${PRS:-0}" -gt 0 ]; then
  CONFLICT_RATIO=$(awk "BEGIN {printf \"%.0f\", ($MERGE_COMMITS_WITH_CHANGES / $PRS) * 100}" || echo 0)
else
  CONFLICT_RATIO=0
fi

# --- Output ---

TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)

echo "TIMESTAMP=\"$TIMESTAMP\""
echo "COMMITS=${COMMITS:-0}"
echo "PRS=${PRS:-0}"
echo "LINES_ADDED=${LINES_ADDED:-0}"
echo "LINES_REMOVED=${LINES_REMOVED:-0}"
echo "CONTRIBUTORS=${CONTRIBUTORS:-0}"
echo "FILES_CHANGED=${FILES_CHANGED:-0}"
echo "COMMITS_SMALL=${COMMITS_SMALL:-0}"
echo "COMMITS_MEDIUM=${COMMITS_MEDIUM:-0}"
echo "COMMITS_LARGE=${COMMITS_LARGE:-0}"
echo "MEDIAN_COMMIT_SIZE=${MEDIAN_COMMIT_SIZE:-0}"
echo "FREQ_PATTERN=\"${FREQ_PATTERN}\""
echo "BUSIEST_DAY_NAME=\"${BUSIEST_DAY_NAME:-Mon}\""
echo "AVG_HOURS_BETWEEN=${AVG_HOURS_BETWEEN:-0}"
echo "FIRST_TIME_CONTRIBUTORS=${FIRST_TIME_CONTRIBUTORS:-0}"
echo "FILE_TYPES=\"${FILE_TYPES}\""
echo "BRANCH_COUNT=${BRANCH_COUNT:-0}"
echo "LOCAL_BRANCH_COUNT=${LOCAL_BRANCH_COUNT:-0}"
echo "NEWEST_BRANCHES=\"${NEWEST_BRANCHES}\""
echo "TOTAL_TAGS=${TOTAL_TAGS:-0}"
echo "RECENT_TAGS=${RECENT_TAGS:-0}"
echo "CONFLICT_RATIO=${CONFLICT_RATIO:-0}"
