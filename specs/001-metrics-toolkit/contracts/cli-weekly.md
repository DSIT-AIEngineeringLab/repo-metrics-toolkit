# Contract: /dsit-metrics-weekly-update Skill

**Type**: Claude Code user-invocable skill
**Invocation**: `/dsit-metrics-weekly-update`
**Allowed tools**: Bash, Read, Write

## Behavior

1. Check `.claude/metrics/baseline.env` exists — error if not
2. Self-bootstrap scripts if missing (same as /baseline)
3. Run `bash .claude/metrics/bin/compare-baseline.sh`
4. Display formatted report (this week + cumulative)
5. Save JSON to `.claude/metrics/weekly-YYYY-MM-DD.json`
6. Save CSV to `.claude/metrics/weekly-YYYY-MM-DD.csv` with header
7. Copy to `.claude/metrics/history/`
8. If hook logs exist, count last 7 days events, include in report + CSV
9. Display submission instructions

## Output

**Files**: `weekly-YYYY-MM-DD.csv`, `weekly-YYYY-MM-DD.json`
**CSV columns**: `week_ending,developer,commits,prs,lines_added,lines_removed,net_lines,contributors,files_changed`
**Enhanced**: adds `tool_uses,test_runs,sessions` when hook data exists

## Error Handling

| Condition | Behavior |
|-----------|----------|
| No baseline | Error: "Run /baseline first" |
| Hook files missing | Skip silently |
| Same date CSV exists | Overwrite |
| Rewritten history | Negative values allowed |
