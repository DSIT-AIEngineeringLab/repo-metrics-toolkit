#!/bin/bash
set -euo pipefail

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "ERROR: Not a git repository" >&2; exit 1; }

TOTAL_COMMITS=$(git rev-list --count HEAD 2>/dev/null || echo 0)
if [ "$TOTAL_COMMITS" -eq 0 ]; then
  echo "HEALTH_SCORE=0"; echo "FREQ_SCORE=0"; echo "DIVERSITY_SCORE=0"
  echo "CHURN_SCORE=0"; echo "VELOCITY_SCORE=0"; echo "AVG_COMMITS_PER_WEEK=0"
  echo "AVG_PRS_PER_WEEK=0"; echo "TOTAL_CONTRIBUTORS=0"; echo "RECENT_CONTRIBUTORS=0"
  echo "HIGH_CHURN_FILES=0"
  exit 0
fi

commits_in_window() {
  local since_days="$1"
  local until_days="$2"
  if [ "$until_days" -eq 0 ]; then
    git log --no-merges --since="$since_days days ago" --oneline 2>/dev/null | wc -l | tr -d ' '
  else
    git log --no-merges --since="$since_days days ago" --until="$until_days days ago" --oneline 2>/dev/null | wc -l | tr -d ' '
  fi
}

WEEK1=$(commits_in_window 7 0)
WEEK2=$(commits_in_window 14 7)
WEEK3=$(commits_in_window 21 14)
WEEK4=$(commits_in_window 28 21)
TOTAL_4W=$((WEEK1 + WEEK2 + WEEK3 + WEEK4))
AVG_COMMITS_PER_WEEK=$((TOTAL_4W / 4))

if [ "$AVG_COMMITS_PER_WEEK" -ge 10 ]; then
  FREQ_SCORE=100
elif [ "$AVG_COMMITS_PER_WEEK" -ge 5 ]; then
  FREQ_SCORE=75
elif [ "$AVG_COMMITS_PER_WEEK" -ge 2 ]; then
  FREQ_SCORE=50
elif [ "$AVG_COMMITS_PER_WEEK" -ge 1 ]; then
  FREQ_SCORE=25
else
  FREQ_SCORE=0
fi

TOTAL_CONTRIBUTORS=$(git log --format='%ae' 2>/dev/null | sort -u | wc -l | tr -d ' ' || echo 0)
RECENT_CONTRIBUTORS=$(git log --since="30 days ago" --format='%ae' 2>/dev/null | sort -u | wc -l | tr -d ' ' || echo 0)

if [ "$TOTAL_CONTRIBUTORS" -gt 0 ]; then
  DIVERSITY_SCORE=$(( (RECENT_CONTRIBUTORS * 100) / TOTAL_CONTRIBUTORS ))
  if [ "$DIVERSITY_SCORE" -gt 100 ]; then DIVERSITY_SCORE=100; fi
else
  DIVERSITY_SCORE=0
fi

HIGH_CHURN_FILES=$(git log --since="30 days ago" --name-only --format="" 2>/dev/null | \
  sort | uniq -c | sort -rn | awk '$1 >= 3 {count++} END {print count+0}' || echo 0)
TOTAL_CHANGED_FILES=$(git log --since="30 days ago" --name-only --format="" 2>/dev/null | \
  sort -u | wc -l | tr -d ' ' || echo 0)

if [ "$TOTAL_CHANGED_FILES" -gt 0 ]; then
  CHURN_RATIO=$(( (HIGH_CHURN_FILES * 100) / TOTAL_CHANGED_FILES ))
  CHURN_SCORE=$((100 - CHURN_RATIO))
  if [ "$CHURN_SCORE" -lt 0 ]; then CHURN_SCORE=0; fi
else
  CHURN_SCORE=50
fi

prs_in_window() {
  local since_days="$1"
  local until_days="$2"
  if [ "$until_days" -eq 0 ]; then
    git log --merges --since="$since_days days ago" --oneline 2>/dev/null | wc -l | tr -d ' '
  else
    git log --merges --since="$since_days days ago" --until="$until_days days ago" --oneline 2>/dev/null | wc -l | tr -d ' '
  fi
}

PR_WEEK1=$(prs_in_window 7 0)
PR_WEEK2=$(prs_in_window 14 7)
PR_WEEK3=$(prs_in_window 21 14)
PR_WEEK4=$(prs_in_window 28 21)
PR_TOTAL_4W=$((PR_WEEK1 + PR_WEEK2 + PR_WEEK3 + PR_WEEK4))
AVG_PRS_PER_WEEK=$((PR_TOTAL_4W / 4))

if [ "$AVG_PRS_PER_WEEK" -ge 5 ]; then
  VELOCITY_SCORE=100
elif [ "$AVG_PRS_PER_WEEK" -ge 3 ]; then
  VELOCITY_SCORE=75
elif [ "$AVG_PRS_PER_WEEK" -ge 1 ]; then
  VELOCITY_SCORE=50
else
  VELOCITY_SCORE=0
fi

HEALTH_SCORE=$(( (FREQ_SCORE + DIVERSITY_SCORE + CHURN_SCORE + VELOCITY_SCORE) / 4 ))

echo "HEALTH_SCORE=$HEALTH_SCORE"
echo "FREQ_SCORE=$FREQ_SCORE"
echo "DIVERSITY_SCORE=$DIVERSITY_SCORE"
echo "CHURN_SCORE=$CHURN_SCORE"
echo "VELOCITY_SCORE=$VELOCITY_SCORE"
echo "AVG_COMMITS_PER_WEEK=$AVG_COMMITS_PER_WEEK"
echo "AVG_PRS_PER_WEEK=$AVG_PRS_PER_WEEK"
echo "TOTAL_CONTRIBUTORS=$TOTAL_CONTRIBUTORS"
echo "RECENT_CONTRIBUTORS=$RECENT_CONTRIBUTORS"
echo "HIGH_CHURN_FILES=$HIGH_CHURN_FILES"
