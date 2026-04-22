---
name: dsit-metrics-weekly-update
description: Generate weekly update report showing changes since baseline. Outputs CSV ready for email submission.
when_to_use: When a developer wants to see what changed this week, generate a report, or create a CSV to submit.
user-invocable: true
allowed-tools: Bash Read Write
---

# Weekly Update Report Generator

Generate a report showing this week's activity and cumulative changes since baseline. Saves CSV and JSON files for submission.

## Safety

- All git commands are read-only — never modifies repo state or working tree
- Warns if rebase, merge, or cherry-pick is in progress
- Only writes to .claude/metrics/ — never touches project files

## Privacy

- Only analyzes git commit metadata (counts only)
- Never accesses file contents, commit messages, author names, or uncommitted changes
- Zero network calls — all data stays local

## Instructions

1. **Check for baseline**:
   ```bash
   if [ ! -f ".claude/metrics/baseline.env" ]; then
     echo "ERROR: No baseline found. Run /baseline first."
   fi
   ```
   If no baseline exists, tell the user to run `/dsit-metrics-baseline` first and stop.

2. **Self-bootstrap scripts if missing** (same as /dsit-metrics-baseline):
   If `.claude/metrics/bin/analyze-repo.sh` does not exist, create all scripts following the same bootstrap process as `/dsit-metrics-baseline` step 1.

3. **Generate update report**:
   ```bash
   eval "$(bash .claude/metrics/bin/compare-baseline.sh)"
   ```

4. **Display formatted results**:
   ```
   Weekly Update: Week Ending <WEEK_ENDING>
   =========================================

   Repository Activity (all contributors):
     Commits:             <WEEK_COMMITS> (small: <SMALL>, medium: <MEDIUM>, large: <LARGE>)
     Median Commit Size:  <WEEK_MEDIAN_COMMIT_SIZE> lines
     PRs Merged:          <WEEK_PRS>
     Lines Added:         <WEEK_LINES_ADDED>
     Lines Removed:       <WEEK_LINES_REMOVED>
     Net Lines:           <WEEK_LINES_NET>
     Active Contributors: <WEEK_CONTRIBUTORS> (<FIRST_TIME> first-time)
     Files Changed:       <WEEK_FILES_CHANGED>
     Busiest Day:         <WEEK_BUSIEST_DAY>
     Avg Time Between Commits: <WEEK_AVG_HOURS> hours
     File Types Changed:  <WEEK_FILE_TYPES>
     Tags Released:       <WEEK_RECENT_TAGS>

   Repository State:
     Branches: <BRANCH_COUNT> remote, <LOCAL_BRANCH_COUNT> local
     Newest:   <NEWEST_BRANCHES>
     Tags:     <TOTAL_TAGS> total

   Cumulative Since Baseline (<BASELINE_TIMESTAMP>):
     Total New Commits: <CUM_COMMITS>
     Total New PRs:     <CUM_PRS>
     Net Lines:         <CUM_LINES_NET>
   ```

5. **Check for hook data and enrich** (optional):
   ```bash
   TOOL_USES=0; TEST_RUNS=0; SESSIONS=0
   TODAY_PREFIX=$(date +%Y-%m-%d)
   SEVEN_DAYS_AGO=$(date -u +%Y-%m-%d -v-7d 2>/dev/null || date -u +%Y-%m-%d -d "7 days ago" 2>/dev/null || echo "0000-00-00")
   if [ -f ".claude/metrics/activity.jsonl" ]; then
     TOOL_USES=$(awk -v since="$SEVEN_DAYS_AGO" '$0 ~ since || $0 > since {count++} END {print count+0}' .claude/metrics/activity.jsonl 2>/dev/null || echo 0)
   fi
   if [ -f ".claude/metrics/tests.jsonl" ]; then
     TEST_RUNS=$(awk -v since="$SEVEN_DAYS_AGO" '$0 ~ since || $0 > since {count++} END {print count+0}' .claude/metrics/tests.jsonl 2>/dev/null || echo 0)
   fi
   if [ -f ".claude/metrics/sessions.jsonl" ]; then
     SESSIONS=$(awk -v since="$SEVEN_DAYS_AGO" '/\"start\"/ && ($0 ~ since || $0 > since) {count++} END {print count+0}' .claude/metrics/sessions.jsonl 2>/dev/null || echo 0)
   fi
   ```
   If any hook data exists, display an additional section:
   ```
   Claude Code Usage:
     Tool Uses:   <TOOL_USES>
     Test Runs:   <TEST_RUNS>
     Sessions:    <SESSIONS>
   ```

6. **Save JSON report**:
   ```bash
   DATE=$(date +%Y-%m-%d)
   cat > .claude/metrics/weekly-$DATE.json << EOF
   {
     "report_type": "weekly_update",
     "developer": "$DEVELOPER",
     "week_ending": "$WEEK_ENDING",
     "this_week": {
       "commits": $WEEK_COMMITS,
       "prs": $WEEK_PRS,
       "lines_added": $WEEK_LINES_ADDED,
       "lines_removed": $WEEK_LINES_REMOVED,
       "lines_net": $WEEK_LINES_NET,
       "contributors": $WEEK_CONTRIBUTORS,
       "files_changed": $WEEK_FILES_CHANGED
     },
     "cumulative_since_baseline": {
       "commits": $CUM_COMMITS,
       "prs": $CUM_PRS,
       "lines_net": $CUM_LINES_NET
     }
   }
   EOF
   ```

7. **Save CSV with header row**:
   ```bash
   DATE=$(date +%Y-%m-%d)
   HEADER="report_type,date,developer,commits,prs,lines_added,lines_removed,net_lines,contributors,files,commits_small,commits_medium,commits_large,median_commit_size,busiest_day,avg_hours_between,first_time_contributors,file_types,recent_tags,conflict_ratio,branches,local_branches,total_tags"
   DATA="weekly,$WEEK_ENDING,$DEVELOPER,$WEEK_COMMITS,$WEEK_PRS,$WEEK_LINES_ADDED,$WEEK_LINES_REMOVED,$WEEK_LINES_NET,$WEEK_CONTRIBUTORS,$WEEK_FILES_CHANGED,$WEEK_COMMITS_SMALL,$WEEK_COMMITS_MEDIUM,$WEEK_COMMITS_LARGE,$WEEK_MEDIAN_COMMIT_SIZE,$WEEK_BUSIEST_DAY,$WEEK_AVG_HOURS,$WEEK_FIRST_TIME,\"$WEEK_FILE_TYPES\",$WEEK_RECENT_TAGS,$WEEK_CONFLICT_RATIO,$BRANCH_COUNT,$LOCAL_BRANCH_COUNT,$TOTAL_TAGS"
   if [ "$TOOL_USES" -gt 0 ] || [ "$TEST_RUNS" -gt 0 ] || [ "$SESSIONS" -gt 0 ]; then
     HEADER="$HEADER,tool_uses,test_runs,sessions"
     DATA="$DATA,$TOOL_USES,$TEST_RUNS,$SESSIONS"
   fi
   echo "$HEADER" > .claude/metrics/weekly-$DATE.csv
   echo "$DATA" >> .claude/metrics/weekly-$DATE.csv
   ```

8. **Copy to history for trend tracking**:
   ```bash
   mkdir -p .claude/metrics/history
   cp .claude/metrics/weekly-$DATE.csv .claude/metrics/history/
   ```

9. **Display file paths and submission instructions**:
   ```
   Files created:
     .claude/metrics/weekly-<DATE>.csv
     .claude/metrics/weekly-<DATE>.json

   To submit:
     Email to: metrics@your-org.gov
     Subject: Weekly Metrics - <DATE>
     Attachment: weekly-<DATE>.csv
   ```
