---
name: dsit-metrics-report
description: Generate a formatted markdown metrics report with trend sparklines and week-over-week comparisons.
when_to_use: When a developer wants a rich summary of repo activity with visual trends and an executive overview.
user-invocable: true
allowed-tools: Bash Read Write
---

# Metrics Report Generator

Generate a rich markdown report with executive summary, this week's metrics, trend sparklines, and cumulative totals.

## Instructions

1. **Check prerequisites and self-bootstrap**: Verify `.claude/metrics/baseline.env` exists. If not, tell user to run `/dsit-metrics-baseline` first and stop.

   If `.claude/metrics/bin/analyze-repo.sh` does not exist, run the full bootstrap from the `/dsit-metrics-baseline` skill (create dirs, write analyze-repo.sh and compare-baseline.sh, chmod +x, update .gitignore).

2. **Self-bootstrap trend-analyzer.sh if missing**: If `.claude/metrics/bin/trend-analyzer.sh` does not exist, create it by running:
   ```bash
   cat > .claude/metrics/bin/trend-analyzer.sh << 'SCRIPTEOF'
   <paste the entire contents of scripts/trend-analyzer.sh here>
   SCRIPTEOF
   chmod +x .claude/metrics/bin/trend-analyzer.sh
   ```
   The script reads `.claude/metrics/history/weekly-*.csv` files, extracts per-week values, computes sparklines using Unicode block characters, and outputs direction/change for each metric as key=value pairs.

3. **Gather current data**:
   ```bash
   eval "$(bash .claude/metrics/bin/compare-baseline.sh)"
   ```

4. **Gather trend data**:
   ```bash
   eval "$(bash .claude/metrics/bin/trend-analyzer.sh)"
   ```

5. **Check for hook data**:
   ```bash
   TOOL_USES=0; TEST_RUNS=0; SESSIONS=0
   [ -f ".claude/metrics/activity.jsonl" ] && TOOL_USES=$(wc -l < .claude/metrics/activity.jsonl | tr -d ' ')
   [ -f ".claude/metrics/tests.jsonl" ] && TEST_RUNS=$(wc -l < .claude/metrics/tests.jsonl | tr -d ' ')
   [ -f ".claude/metrics/sessions.jsonl" ] && SESSIONS=$(grep -c '"start"' .claude/metrics/sessions.jsonl 2>/dev/null || echo 0)
   ```

6. **Generate and display markdown report**:

   ```markdown
   # Metrics Report: Week Ending <WEEK_ENDING>

   ## Executive Summary

   <1-2 sentence summary based on the data: e.g., "Active week with N commits from N contributors. Code grew by +N net lines.">

   ## This Week

   | Metric | Value | Trend |
   |--------|-------|-------|
   | Commits | <WEEK_COMMITS> | <arrow based on TREND_COMMITS_DIRECTION> |
   | PRs Merged | <WEEK_PRS> | <arrow> |
   | Lines Added | <WEEK_LINES_ADDED> | |
   | Lines Removed | <WEEK_LINES_REMOVED> | |
   | Net Lines | <WEEK_LINES_NET> | <arrow based on TREND_LINES_DIRECTION> |
   | Contributors | <WEEK_CONTRIBUTORS> | <arrow based on TREND_CONTRIBS_DIRECTION> |
   | Files Changed | <WEEK_FILES_CHANGED> | |

   ## Trends (last <TREND_WEEKS> weeks)

   Commits:      <TREND_COMMITS_SPARK>  (<TREND_COMMITS_DIRECTION> <TREND_COMMITS_CHANGE>)
   Lines Added:  <TREND_LINES_SPARK>  (<TREND_LINES_DIRECTION> <TREND_LINES_CHANGE>)
   Contributors: <TREND_CONTRIBS_SPARK>  (<TREND_CONTRIBS_DIRECTION> <TREND_CONTRIBS_CHANGE>)

   ## Cumulative Since Baseline (<BASELINE_TIMESTAMP>)

   - Total New Commits: <CUM_COMMITS>
   - Total New PRs: <CUM_PRS>
   - Net Lines: <CUM_LINES_NET>
   ```

   If trend data is not available (TREND_AVAILABLE=0), skip the Trends section and note "Run /dsit-metrics-weekly-update over multiple weeks to see trends."

   If hook data exists (any count > 0), add:
   ```markdown
   ## Claude Code Usage

   - Tool Uses: <TOOL_USES>
   - Test Runs: <TEST_RUNS>
   - Sessions: <SESSIONS>
   ```

7. **Save report**:
   ```bash
   DATE=$(date +%Y-%m-%d)
   # Save the markdown report to .claude/metrics/report-$DATE.md
   ```

8. Display the file path to the saved report.
