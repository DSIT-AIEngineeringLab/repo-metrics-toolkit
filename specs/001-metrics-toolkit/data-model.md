# Data Model: Claude Code Metrics Toolkit

**Date**: 2026-04-21 (v2 — simplified)

## Entities

### Baseline (.env format)

**Storage**: `.claude/metrics/baseline.env`
**Format**: Shell-sourceable key=value pairs

```bash
BASELINE_TIMESTAMP="2026-04-21T10:00:00Z"
BASELINE_COMMITS=1245
BASELINE_PRS=234
BASELINE_LINES_ADDED=67890
BASELINE_LINES_REMOVED=22212
BASELINE_CONTRIBUTORS=12
BASELINE_FILES=567
```

**Lifecycle**: Created once per repo. Overwritable with confirmation.

### Baseline CSV

**Storage**: `.claude/metrics/baseline.csv`
**Columns**: `type,developer,timestamp,commits,prs_merged,lines_added,lines_removed,contributors,files`

### Weekly Update JSON

**Storage**: `.claude/metrics/weekly-YYYY-MM-DD.json`

```json
{
  "report_type": "weekly_update",
  "developer": "$USER",
  "week_ending": "2026-04-21",
  "this_week": {
    "commits": 8, "prs": 2,
    "lines_added": 342, "lines_removed": 156, "lines_net": 186,
    "contributors": 3, "files_changed": 12
  },
  "cumulative_since_baseline": {
    "commits": 89, "prs": 15, "lines_net": 4523
  }
}
```

### Weekly Update CSV

**Storage**: `.claude/metrics/weekly-YYYY-MM-DD.csv`
**Columns**: `week_ending,developer,commits,prs,lines_added,lines_removed,net_lines,contributors,files_changed`
**Enhanced** (with hooks): adds `tool_uses,test_runs,sessions`

### History Snapshots

**Storage**: `.claude/metrics/history/weekly-YYYY-MM-DD.csv`
**Purpose**: Copies of weekly CSVs used by trend-analyzer.sh for week-over-week analysis and sparklines.

### Health Score

**Storage**: `.claude/metrics/health-YYYY-MM-DD.json`
**Fields**: overall_score (0-100), commit_frequency_score, contributor_diversity_score, churn_rate_score, pr_velocity_score, recommendations[]

### Activity Logs (Optional)

**Storage**: `.claude/metrics/activity.jsonl`, `tests.jsonl`, `sessions.jsonl`
**Format**: One JSON object per line, each with timestamp and event type.

## Relationships

```
Baseline ←─ referenced by ─→ Weekly Updates (delta calculation)
Weekly Updates ──→ copied to ──→ History (trend tracking)
History ──→ read by ──→ Trend Analyzer + Metrics Report
Activity Logs ──→ enrich ──→ Weekly Update (optional counts)
All Metrics ──→ consolidated by ──→ Metrics Export
```
