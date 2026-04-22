---
name: dsit-metrics-desktop
description: Export all metrics to a named folder on your Desktop, ready to zip and email or drop in a shared drive.
when_to_use: When a developer wants to share metrics with their team by exporting everything to an easy-to-find location.
user-invocable: true
allowed-tools: Bash Read Write
---

# Export Metrics to Desktop

Copies all metrics from this repo to a clean, named folder on your Desktop. Ready to zip, email, or drop into a shared drive.

## Instructions

1. **Check metrics exist**:
   ```bash
   if [ ! -f ".claude/metrics/baseline.env" ] && [ ! -d ".claude/metrics" ]; then
     echo "No metrics found. Run /dsit-metrics-baseline first."
   fi
   ```
   If no metrics exist, tell the user and stop.

2. **Determine repo name and create export folder**:
   ```bash
   REPO_NAME=$(basename "$(git rev-parse --show-toplevel 2>/dev/null || pwd)")
   DATE=$(date +%Y-%m-%d)
   if [ -d "$HOME/Desktop" ]; then
     EXPORT_DIR="$HOME/Desktop/metrics-${REPO_NAME}-${DATE}"
   else
     EXPORT_DIR="$HOME/metrics-${REPO_NAME}-${DATE}"
   fi
   mkdir -p "$EXPORT_DIR"
   ```

3. **Copy all metrics files**:
   ```bash
   # Copy baseline
   cp .claude/metrics/baseline.env "$EXPORT_DIR/" 2>/dev/null || true
   cp .claude/metrics/baseline.csv "$EXPORT_DIR/" 2>/dev/null || true

   # Copy all weekly reports
   cp .claude/metrics/weekly-*.csv "$EXPORT_DIR/" 2>/dev/null || true
   cp .claude/metrics/weekly-*.json "$EXPORT_DIR/" 2>/dev/null || true

   # Copy health and report files if they exist
   cp .claude/metrics/health-*.json "$EXPORT_DIR/" 2>/dev/null || true
   cp .claude/metrics/report-*.md "$EXPORT_DIR/" 2>/dev/null || true

   # Copy any existing exports
   cp .claude/metrics/export-*.csv "$EXPORT_DIR/" 2>/dev/null || true
   cp .claude/metrics/export-*.json "$EXPORT_DIR/" 2>/dev/null || true
   ```

4. **Generate a consolidated summary CSV if multiple weeks exist**:
   ```bash
   WEEKLY_COUNT=$(ls "$EXPORT_DIR"/weekly-*.csv 2>/dev/null | wc -l | tr -d ' ')
   if [ "$WEEKLY_COUNT" -gt 0 ]; then
     # Take the header from the first weekly CSV
     head -1 "$(ls "$EXPORT_DIR"/weekly-*.csv | head -1)" > "$EXPORT_DIR/all-weeks.csv"
     # Append data rows from all weekly CSVs (skip header of each)
     for csv in "$EXPORT_DIR"/weekly-*.csv; do
       tail -1 "$csv" >> "$EXPORT_DIR/all-weeks.csv"
     done
   fi
   ```

5. **Generate a human-readable summary text file**:

   Create a `summary.txt` in the export folder with:
   ```
   Metrics Export: <REPO_NAME>
   Generated: <DATE>

   Baseline:
     <read and display baseline.env values>

   Weekly Reports: <count> files
     Date range: <earliest> to <latest>

   Files in this folder:
     <list all files>

   These files can be opened in Excel, Google Sheets, or any CSV viewer.
   To share: zip this folder and email it, or drop it in a shared drive.
   ```

6. **Display result**:
   ```
   Exported to Desktop
   ====================

   Folder: ~/Desktop/metrics-<REPO_NAME>-<DATE>/

   Contents:
     <list files with sizes>

   Next steps:
     - Open all-weeks.csv in a spreadsheet for the full picture
     - Zip and email the folder to your metrics team
     - Or drop it in a shared drive
   ```

   Show the full path to the folder so the user can navigate to it.
