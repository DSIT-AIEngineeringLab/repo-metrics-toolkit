---
name: dsit-metrics-export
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

   If no files found, tell user to run `/dsit-metrics-baseline` and `/dsit-metrics-weekly-update` first.

2. **Build consolidated CSV**: Baseline CSVs have 23 columns. Weekly CSVs may have 26 columns if hooks added `tool_uses,test_runs,sessions`. Use the widest header so all rows align, padding shorter rows with empty values:
   ```bash
   DATE=$(date +%Y-%m-%d)
   OUTPUT=".claude/metrics/export-$DATE.csv"

   # Find the widest header (weekly CSVs may have hook columns)
   WIDEST_HEADER=$(head -1 "$BASELINE_CSV")
   WIDEST_COLS=$(echo "$WIDEST_HEADER" | awk -F',' '{print NF}')
   for csv in $(ls .claude/metrics/weekly-*.csv 2>/dev/null | sort); do
     H=$(head -1 "$csv")
     COLS=$(echo "$H" | awk -F',' '{print NF}')
     if [ "$COLS" -gt "$WIDEST_COLS" ]; then
       WIDEST_HEADER="$H"
       WIDEST_COLS="$COLS"
     fi
   done
   echo "$WIDEST_HEADER" > "$OUTPUT"

   # Add baseline data row, padding with empty columns if needed
   BASELINE_DATA=$(tail -1 "$BASELINE_CSV")
   BASELINE_COLS=$(echo "$BASELINE_DATA" | awk -F',' '{print NF}')
   PAD=""
   for i in $(seq 1 $((WIDEST_COLS - BASELINE_COLS))); do PAD="$PAD,"; done
   echo "${BASELINE_DATA}${PAD}" >> "$OUTPUT"

   # Add all weekly data rows (skip headers), padding if needed
   for csv in $(ls .claude/metrics/weekly-*.csv 2>/dev/null | sort); do
     ROW=$(tail -1 "$csv")
     ROW_COLS=$(echo "$ROW" | awk -F',' '{print NF}')
     PAD=""
     for i in $(seq 1 $((WIDEST_COLS - ROW_COLS))); do PAD="$PAD,"; done
     echo "${ROW}${PAD}" >> "$OUTPUT"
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
