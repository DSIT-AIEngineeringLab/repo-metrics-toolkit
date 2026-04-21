---
name: baseline
description: Establish baseline metrics for this repository. Run once per repo to snapshot git history.
user-invocable: true
allowed-tools: Bash Read Write
---

# Baseline Metrics Generator

Establish initial baseline metrics for this repository by analyzing the entire git commit history. Run once per repo. Self-bootstraps all required scripts on first run.

## Privacy Notice

- Only analyzes git commit metadata (aggregate counts only)
- Never accesses file contents, commit messages, or uncommitted changes
- Author emails are counted for contributor totals but never stored

## Instructions

1. **Self-bootstrap if needed**: Check if `.claude/scripts/analyze-repo.sh` exists. If it does not exist, bootstrap everything:

   Create directories:
   ```bash
   mkdir -p .claude/scripts .claude/metrics .claude/metrics/history
   ```

   Write analyze-repo.sh — this is the exact source script, copy it verbatim:
   ```bash
   cat > .claude/scripts/analyze-repo.sh << 'SCRIPTEOF'
   #!/bin/bash
   set -eu
   git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "ERROR: Not a git repository" >&2; exit 1; }
   SINCE="${1:-}"
   if [ -n "$SINCE" ]; then
     COMMITS=$(git log --no-merges --since="$SINCE" --oneline 2>/dev/null | wc -l | tr -d ' ' || echo 0)
     PRS=$(git log --merges --since="$SINCE" --oneline 2>/dev/null | wc -l | tr -d ' ' || echo 0)
     STATS=$(git log --since="$SINCE" --numstat --format="" 2>/dev/null | awk '{if($1!="-") added+=$1; if($2!="-") removed+=$2} END {printf "%d|%d", added+0, removed+0}' || echo "0|0")
     LINES_ADDED=$(echo "$STATS" | cut -d'|' -f1); LINES_REMOVED=$(echo "$STATS" | cut -d'|' -f2)
     CONTRIBUTORS=$(git log --since="$SINCE" --format='%ae' 2>/dev/null | sort -u | wc -l | tr -d ' ' || echo 0)
     FILES_CHANGED=$(git log --since="$SINCE" --name-only --format="" 2>/dev/null | sort -u | wc -l | tr -d ' ' || echo 0)
   else
     COMMITS=$(git log --no-merges --oneline 2>/dev/null | wc -l | tr -d ' ' || echo 0)
     PRS=$(git log --merges --oneline 2>/dev/null | wc -l | tr -d ' ' || echo 0)
     STATS=$(git log --numstat --format="" 2>/dev/null | awk '{if($1!="-") added+=$1; if($2!="-") removed+=$2} END {printf "%d|%d", added+0, removed+0}' || echo "0|0")
     LINES_ADDED=$(echo "$STATS" | cut -d'|' -f1); LINES_REMOVED=$(echo "$STATS" | cut -d'|' -f2)
     CONTRIBUTORS=$(git log --format='%ae' 2>/dev/null | sort -u | wc -l | tr -d ' ' || echo 0)
     FILES_CHANGED=$(git ls-files 2>/dev/null | wc -l | tr -d ' ' || echo 0)
   fi
   TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)
   echo "TIMESTAMP=\"$TIMESTAMP\""; echo "COMMITS=${COMMITS:-0}"; echo "PRS=${PRS:-0}"
   echo "LINES_ADDED=${LINES_ADDED:-0}"; echo "LINES_REMOVED=${LINES_REMOVED:-0}"
   echo "CONTRIBUTORS=${CONTRIBUTORS:-0}"; echo "FILES_CHANGED=${FILES_CHANGED:-0}"
   SCRIPTEOF
   chmod +x .claude/scripts/analyze-repo.sh
   ```

   Write compare-baseline.sh:
   ```bash
   cat > .claude/scripts/compare-baseline.sh << 'SCRIPTEOF'
   #!/bin/bash
   set -euo pipefail
   git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { echo "ERROR: Not a git repository" >&2; exit 1; }
   SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
   if [ ! -f ".claude/metrics/baseline.env" ]; then echo "ERROR: No baseline found. Run /baseline first." >&2; exit 1; fi
   source .claude/metrics/baseline.env
   BASELINE_COMMITS="${COMMITS:-0}"; BASELINE_PRS="${PRS:-0}"
   BASELINE_LINES_ADDED="${LINES_ADDED:-0}"; BASELINE_LINES_REMOVED="${LINES_REMOVED:-0}"
   BASELINE_LINES_NET=$((BASELINE_LINES_ADDED - BASELINE_LINES_REMOVED)); BASELINE_TS="${TIMESTAMP:-unknown}"
   eval "$(bash "$SCRIPT_DIR/analyze-repo.sh" "7 days ago")"
   WEEK_COMMITS="${COMMITS:-0}"; WEEK_PRS="${PRS:-0}"
   WEEK_LINES_ADDED="${LINES_ADDED:-0}"; WEEK_LINES_REMOVED="${LINES_REMOVED:-0}"
   WEEK_LINES_NET=$((WEEK_LINES_ADDED - WEEK_LINES_REMOVED))
   WEEK_CONTRIBUTORS="${CONTRIBUTORS:-0}"; WEEK_FILES_CHANGED="${FILES_CHANGED:-0}"
   eval "$(bash "$SCRIPT_DIR/analyze-repo.sh")"
   CURRENT_COMMITS="${COMMITS:-0}"; CURRENT_PRS="${PRS:-0}"
   CURRENT_LINES_NET=$(( (${LINES_ADDED:-0}) - (${LINES_REMOVED:-0}) ))
   CUM_COMMITS=$((CURRENT_COMMITS - BASELINE_COMMITS)); CUM_PRS=$((CURRENT_PRS - BASELINE_PRS))
   CUM_LINES_NET=$((CURRENT_LINES_NET - BASELINE_LINES_NET))
   DEVELOPER="${USER:-unknown}"; WEEK_ENDING=$(date +%Y-%m-%d)
   echo "BASELINE_TIMESTAMP=\"$BASELINE_TS\""; echo "BASELINE_COMMITS=$BASELINE_COMMITS"
   echo "BASELINE_PRS=$BASELINE_PRS"; echo "BASELINE_LINES_NET=$BASELINE_LINES_NET"
   echo "WEEK_ENDING=\"$WEEK_ENDING\""; echo "DEVELOPER=\"$DEVELOPER\""
   echo "WEEK_COMMITS=$WEEK_COMMITS"; echo "WEEK_PRS=$WEEK_PRS"
   echo "WEEK_LINES_ADDED=$WEEK_LINES_ADDED"; echo "WEEK_LINES_REMOVED=$WEEK_LINES_REMOVED"
   echo "WEEK_LINES_NET=$WEEK_LINES_NET"; echo "WEEK_CONTRIBUTORS=$WEEK_CONTRIBUTORS"
   echo "WEEK_FILES_CHANGED=$WEEK_FILES_CHANGED"
   echo "CUM_COMMITS=$CUM_COMMITS"; echo "CUM_PRS=$CUM_PRS"; echo "CUM_LINES_NET=$CUM_LINES_NET"
   SCRIPTEOF
   chmod +x .claude/scripts/compare-baseline.sh
   ```

   Add to .gitignore:
   ```bash
   grep -qF '.claude/metrics/' .gitignore 2>/dev/null || echo '.claude/metrics/' >> .gitignore
   ```

2. **Check if baseline already exists**:
   ```bash
   if [ -f ".claude/metrics/baseline.env" ]; then
     echo "Existing baseline found:"
     cat .claude/metrics/baseline.env
   fi
   ```
   If a baseline exists, display it and ask the user if they want to overwrite. If they decline, stop here.

3. **Generate baseline**:
   ```bash
   bash .claude/scripts/analyze-repo.sh > .claude/metrics/baseline.env
   source .claude/metrics/baseline.env
   ```

4. **Save CSV with header row**:
   ```bash
   echo "type,developer,timestamp,commits,prs,lines_added,lines_removed,contributors,files,commits_small,commits_medium,commits_large,median_commit_size,busiest_day,avg_hours_between_commits,file_types,branches,tags" > .claude/metrics/baseline.csv
   echo "baseline,${USER:-unknown},$TIMESTAMP,$COMMITS,$PRS,$LINES_ADDED,$LINES_REMOVED,$CONTRIBUTORS,$FILES_CHANGED,$COMMITS_SMALL,$COMMITS_MEDIUM,$COMMITS_LARGE,$MEDIAN_COMMIT_SIZE,$BUSIEST_DAY_NAME,$AVG_HOURS_BETWEEN,\"$FILE_TYPES\",$BRANCH_COUNT,$TOTAL_TAGS" >> .claude/metrics/baseline.csv
   ```

5. **Display results** in this format:
   ```
   Baseline Established
   ====================

   Repository Totals (All Time):
     Commits:        <COMMITS>
     PRs Merged:     <PRS>
     Lines Added:    <LINES_ADDED>
     Lines Removed:  <LINES_REMOVED>
     Net Lines:      <LINES_ADDED - LINES_REMOVED>
     Contributors:   <CONTRIBUTORS>
     Files:          <FILES_CHANGED>

   Saved to:
     .claude/metrics/baseline.env
     .claude/metrics/baseline.csv

   Next steps:
     Run /weekly-update each week to track changes
     Email the CSV to your metrics team
   ```
