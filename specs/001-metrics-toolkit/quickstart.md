# Quickstart: Claude Code Metrics Toolkit

## Prerequisites

- git
- Claude Code

That's it. No jq, no python, no node.

## Install (30 seconds)

From the toolkit repo in Claude Code:
```
/metrics-install
```
Or manually:
```bash
cp -r skills/* ~/.claude/skills/
```

## Establish baseline (once per repo)
```
/baseline
```
Takes < 1 second. Snapshots current repo state without scanning full history.

## Weekly updates
```
/weekly-update
```
Scans last 7 days only. Outputs CSV to `.claude/metrics/weekly-YYYY-MM-DD.csv`.

## Advanced
```
/metrics-report     # markdown summary with trend sparklines
/metrics-health     # repo health score (0-100)
/metrics-compare    # compare time periods or branches
/metrics-export     # consolidated export of all history
/metrics-desktop    # copy metrics to ~/Desktop for sharing
/metrics-setup      # install optional activity hooks
```

## Safety

All git commands are read-only. Safe to run on your active working copy. Only writes to `.claude/` directory.

## Uninstall

```bash
rm -rf ~/.claude/skills/{baseline,weekly-update,metrics-install,metrics-report,metrics-health,metrics-compare,metrics-export,metrics-setup,metrics-desktop}
rm -rf .claude/metrics/ .claude/scripts/ .claude/hooks/
```
