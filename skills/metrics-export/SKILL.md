---
name: metrics-export
description: Export all historical metrics as a single consolidated CSV and JSON file for archival or analysis.
when_to_use: When a developer wants to combine all baseline and weekly data into one file for sharing or import.
user-invocable: true
allowed-tools: Bash Read Write
---

# Metrics Export

Consolidate all baseline and weekly CSV files into a single export for archival or analysis.

## Instructions

1. **Scan for metrics files**:
   ```bash
   BASELINE_CSV=".claude/metrics/baseline.csv"
   WEEKLY_CSVS=$(ls .claude/metrics/weekly-*.csv 2>/dev/null || true)
   ```

   If no files found, tell user to run `/baseline` and `/weekly-update` first.

2. **Build consolidated CSV**: Both baseline and weekly CSVs now use the same unified schema (report_type,date,developer,...,total_tags — 23 columns). Simply concatenate them:
   ```bash
   DATE=$(date +%Y-%m-%d)
   OUTPUT=".claude/metrics/export-$DATE.csv"

   # Write header (same as both baseline and weekly CSVs)
   head -1 "$BASELINE_CSV" > "$OUTPUT"

   # Add baseline data row
   tail -1 "$BASELINE_CSV" >> "$OUTPUT"

   # Add all weekly data rows (skip headers)
   for csv in $(ls .claude/metrics/weekly-*.csv 2>/dev/null | sort); do
     tail -1 "$csv" >> "$OUTPUT"
   done
   ```

3. **Build consolidated JSON**:
   ```bash
   JSON_OUTPUT=".claude/metrics/export-$DATE.json"
   echo '{"baseline":' > "$JSON_OUTPUT"
   if [ -f ".claude/metrics/baseline.env" ]; then
     while IFS='=' read -r key value; do
       value="${value%\"}"
       value="${value#\"}"
       case "$key" in
         TIMESTAMP) B_TS="$value" ;;
         COMMITS) B_COMMITS="$value" ;;
         PRS) B_PRS="$value" ;;
         LINES_ADDED) B_LA="$value" ;;
         LINES_REMOVED) B_LR="$value" ;;
         CONTRIBUTORS) B_CONTRIBS="$value" ;;
         FILES_CHANGED) B_FILES="$value" ;;
       esac
     done < .claude/metrics/baseline.env
     printf '{"timestamp":"%s","commits":%d,"prs":%d,"lines_added":%d,"lines_removed":%d,"contributors":%d,"files":%d}' \
       "$B_TS" "$B_COMMITS" "$B_PRS" "$B_LA" "$B_LR" "$B_CONTRIBS" "$B_FILES" >> "$JSON_OUTPUT"
   else
     echo 'null' >> "$JSON_OUTPUT"
   fi
   echo ',"weekly":[' >> "$JSON_OUTPUT"
   FIRST=true
   for json in $(ls .claude/metrics/weekly-*.json 2>/dev/null | sort); do
     if [ "$FIRST" = true ]; then FIRST=false; else echo ',' >> "$JSON_OUTPUT"; fi
     cat "$json" >> "$JSON_OUTPUT"
   done
   echo ']}' >> "$JSON_OUTPUT"
   ```

4. **Display summary**:
   ```
   Metrics Export Complete
   ======================

   Files created:
     .claude/metrics/export-<DATE>.csv
     .claude/metrics/export-<DATE>.json

   Contents:
     Baseline: 1 record
     Weekly updates: <N> records
     Date range: <earliest> to <latest>
     Total rows: <N>

   These files can be imported into any spreadsheet or data analysis tool.
   ```
