# Quickstart: Claude Code Metrics Toolkit

## Prerequisites

- git
- Claude Code

That's it. No jq, no python, no node.

## Install (30 seconds)

**Option A — Ask Claude to install it:**
```
clone github.com/org/claude-metrics-toolkit and install the skills globally
```

**Option B — Manual:**
```bash
git clone github.com/org/claude-metrics-toolkit /tmp/metrics-toolkit
cp -r /tmp/metrics-toolkit/skills/* ~/.claude/skills/
```

## Use

### Establish baseline (once per repo)
```
/baseline
```
Creates `.claude/metrics/baseline.env` and `.claude/metrics/baseline.csv`

### Weekly updates
```
/weekly-update
```
Creates `.claude/metrics/weekly-YYYY-MM-DD.csv` — email this to your metrics team.

### Advanced commands
```
/metrics-report     # Formatted markdown summary with trends
/metrics-health     # Repo health score (0-100)
/metrics-compare    # Compare time periods or branches
/metrics-export     # Consolidated export of all history
```

### Optional: activity hooks
```
/metrics-setup
```
Installs hooks that track Claude Code tool usage, test runs, and sessions. Data enriches weekly reports.

## Uninstall

```bash
# Remove global skills
rm -rf ~/.claude/skills/{baseline,weekly-update,metrics-report,metrics-health,metrics-compare,metrics-export,metrics-setup}

# Remove per-project data
rm -rf .claude/metrics/ .claude/scripts/ .claude/hooks/
```
