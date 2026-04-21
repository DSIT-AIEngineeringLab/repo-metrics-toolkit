---
name: metrics-export
description: Export all historical metrics as a consolidated CSV and JSON file.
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

2. **Build consolidated CSV**:
   ```bash
   DATE=$(date +%Y-%m-%d)
   OUTPUT=".claude/metrics/export-$DATE.csv"

   # Write header
   echo "source,week_ending,developer,commits,prs,lines_added,lines_removed,net_lines,contributors,files_changed" > "$OUTPUT"

   # Add baseline row
   if [ -f "$BASELINE_CSV" ]; then
     tail -1 "$BASELINE_CSV" | while IFS=',' read -r type developer ts commits prs added removed contribs files; do
       NET=$((added - removed))
       echo "baseline,,$developer,$commits,$prs,$added,$removed,$NET,$contribs,$files" >> "$OUTPUT"
     done
   fi

   # Add weekly rows (prepend "weekly," source column to match export header)
   for csv in $WEEKLY_CSVS; do
     tail -1 "$csv" | while IFS= read -r line; do
       echo "weekly,$line" >> "$OUTPUT"
     done
   done
   ```

3. **Build consolidated JSON**:
   ```bash
   JSON_OUTPUT=".claude/metrics/export-$DATE.json"
   echo '{"baseline":' > "$JSON_OUTPUT"
   if [ -f ".claude/metrics/baseline.env" ]; then
     source .claude/metrics/baseline.env
     printf '{"timestamp":"%s","commits":%d,"prs":%d,"lines_added":%d,"lines_removed":%d,"contributors":%d,"files":%d}' \
       "$TIMESTAMP" "$COMMITS" "$PRS" "$LINES_ADDED" "$LINES_REMOVED" "$CONTRIBUTORS" "$FILES_CHANGED" >> "$JSON_OUTPUT"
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
