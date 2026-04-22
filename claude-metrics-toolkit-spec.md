# Claude Code Metrics Toolkit
## Baseline + Weekly Updates for Government Departments

**Version:** 1.0  
**Date:** 2026-04-21  
**Philosophy:** Local-only, baseline-driven, developer-controlled

---

## The Concept

Each developer establishes a **baseline** of their repo metrics, then generates **weekly update reports** showing what changed. No automatic uploads - developers manually send CSVs when convenient.

### Developer Workflow

```
Week 0: Install toolkit → Run /baseline → Baseline established
Week 1: Run /dsit-metrics-weekly-update → CSV shows changes → Email CSV to metrics team
Week 2: Run /dsit-metrics-weekly-update → CSV shows changes → Email CSV to metrics team
...
```

### What You Measure

**Baseline (one-time):**
- Total commits, PRs, lines of code
- Contributors, file count
- Initial code coverage, vulnerabilities

**Weekly Updates:**
- New commits, PRs this week
- Lines added/removed this week
- Active contributors this week
- Coverage change, new vulnerabilities

---

## Quick Start

```bash
# 1. Install (one-time, 2 minutes)
cd /your/repo
mkdir -p .claude/{metrics,scripts,skills/{baseline,weekly-update}}
# Copy scripts + skills (see below)

# 2. Establish baseline
claude
/baseline

# 3. Each week, generate update
/dsit-metrics-weekly-update

# 4. Email the CSV
# Attachment: .claude/metrics/weekly-2026-04-21.csv
```

---

## Implementation

### Directory Structure

```
.claude/
├── metrics/
│   ├── baseline.json           ← Initial state (saved once)
│   ├── weekly-2026-04-21.csv   ← This week's update
│   └── weekly-2026-04-28.csv   ← Next week's update
├── scripts/
│   ├── analyze-repo.sh         ← Get current repo stats
│   └── compare-baseline.sh     ← Calculate delta from baseline
└── skills/
    ├── baseline/SKILL.md       ← Generate baseline
    └── weekly-update/SKILL.md  ← Generate weekly update
```

---

### Script 1: Repo Analyzer

**File:** `.claude/metrics/bin/analyze-repo.sh`

```bash
#!/bin/bash
# Analyze current repo state
set -euo pipefail

SINCE="${1:-}"  # Optional: "7 days ago"

# If SINCE provided, get delta stats
if [ -n "$SINCE" ]; then
  # Weekly changes
  COMMITS=$(git log --no-merges --since="$SINCE" --oneline 2>/dev/null | wc -l | tr -d ' ')
  PRS=$(git log --merges --since="$SINCE" --oneline 2>/dev/null | wc -l | tr -d ' ')
  
  STATS=$(git log --since="$SINCE" --numstat --format="" 2>/dev/null | \
    awk '{added+=$1; removed+=$2} END {printf "%d|%d", added, removed}')
  LINES_ADDED=$(echo "$STATS" | cut -d'|' -f1)
  LINES_REMOVED=$(echo "$STATS" | cut -d'|' -f2)
  
  CONTRIBUTORS=$(git log --since="$SINCE" --format='%ae' 2>/dev/null | sort -u | wc -l | tr -d ' ')
  
  FILES_CHANGED=$(git log --since="$SINCE" --name-only --format="" 2>/dev/null | sort -u | wc -l | tr -d ' ')
else
  # Baseline (entire history)
  COMMITS=$(git log --no-merges --oneline 2>/dev/null | wc -l | tr -d ' ')
  PRS=$(git log --merges --oneline 2>/dev/null | wc -l | tr -d ' ')
  
  STATS=$(git log --numstat --format="" 2>/dev/null | \
    awk '{added+=$1; removed+=$2} END {printf "%d|%d", added, removed}')
  LINES_ADDED=$(echo "$STATS" | cut -d'|' -f1)
  LINES_REMOVED=$(echo "$STATS" | cut -d'|' -f2)
  
  CONTRIBUTORS=$(git log --format='%ae' 2>/dev/null | sort -u | wc -l | tr -d ' ')
  
  FILES_CHANGED=$(git ls-files 2>/dev/null | wc -l | tr -d ' ')
fi

# Output JSON
cat <<EOF
{
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "commits": ${COMMITS:-0},
  "prs_merged": ${PRS:-0},
  "lines_added": ${LINES_ADDED:-0},
  "lines_removed": ${LINES_REMOVED:-0},
  "contributors": ${CONTRIBUTORS:-0},
  "files_changed": ${FILES_CHANGED:-0}
}
EOF
```

**Make executable:**
```bash
chmod +x .claude/metrics/bin/analyze-repo.sh
```

**Test:**
```bash
# Baseline (all time)
.claude/metrics/bin/analyze-repo.sh

# Weekly (last 7 days)
.claude/metrics/bin/analyze-repo.sh "7 days ago"
```

---

### Script 2: Delta Calculator

**File:** `.claude/metrics/bin/compare-baseline.sh`

```bash
#!/bin/bash
# Calculate changes since baseline
set -euo pipefail

DEPT_ID="${DEPT_ID:-unknown}"
DEVELOPER="${USER:-unknown}"

# Check for baseline
if [ ! -f ".claude/metrics/baseline.json" ]; then
  echo "ERROR: No baseline found. Run /baseline first."
  exit 1
fi

# Get baseline
BASELINE=$(cat .claude/metrics/baseline.json)

# Get current week's activity (last 7 days)
WEEKLY=$(bash .claude/metrics/bin/analyze-repo.sh "7 days ago")

# Extract values
BASELINE_COMMITS=$(echo "$BASELINE" | jq -r '.commits')
BASELINE_PRS=$(echo "$BASELINE" | jq -r '.prs_merged')
BASELINE_LINES=$(echo "$BASELINE" | jq -r '(.lines_added - .lines_removed)')

WEEK_COMMITS=$(echo "$WEEKLY" | jq -r '.commits')
WEEK_PRS=$(echo "$WEEKLY" | jq -r '.prs_merged')
WEEK_LINES_ADDED=$(echo "$WEEKLY" | jq -r '.lines_added')
WEEK_LINES_REMOVED=$(echo "$WEEKLY" | jq -r '.lines_removed')
WEEK_LINES_NET=$(echo "$WEEKLY" | jq -r '(.lines_added - .lines_removed)')
WEEK_CONTRIBUTORS=$(echo "$WEEKLY" | jq -r '.contributors')
WEEK_FILES=$(echo "$WEEKLY" | jq -r '.files_changed')

# Get current totals
CURRENT=$(bash .claude/metrics/bin/analyze-repo.sh)
CURRENT_COMMITS=$(echo "$CURRENT" | jq -r '.commits')
CURRENT_PRS=$(echo "$CURRENT" | jq -r '.prs_merged')
CURRENT_LINES=$(echo "$CURRENT" | jq -r '(.lines_added - .lines_removed)')

# Calculate cumulative growth
TOTAL_COMMITS_SINCE_BASELINE=$((CURRENT_COMMITS - BASELINE_COMMITS))
TOTAL_PRS_SINCE_BASELINE=$((CURRENT_PRS - BASELINE_PRS))
TOTAL_LINES_SINCE_BASELINE=$((CURRENT_LINES - BASELINE_LINES))

# Output JSON
cat <<EOF
{
  "report_type": "weekly_update",
  "department_id": "$DEPT_ID",
  "developer": "$DEVELOPER",
  "week_ending": "$(date +%Y-%m-%d)",
  "baseline": {
    "established": "$(echo "$BASELINE" | jq -r '.timestamp')",
    "commits": $BASELINE_COMMITS,
    "prs": $BASELINE_PRS,
    "lines_net": $BASELINE_LINES
  },
  "this_week": {
    "commits": $WEEK_COMMITS,
    "prs": $WEEK_PRS,
    "lines_added": $WEEK_LINES_ADDED,
    "lines_removed": $WEEK_LINES_REMOVED,
    "lines_net": $WEEK_LINES_NET,
    "contributors": $WEEK_CONTRIBUTORS,
    "files_changed": $WEEK_FILES
  },
  "cumulative_since_baseline": {
    "commits": $TOTAL_COMMITS_SINCE_BASELINE,
    "prs": $TOTAL_PRS_SINCE_BASELINE,
    "lines_net": $TOTAL_LINES_SINCE_BASELINE
  }
}
EOF
```

**Make executable:**
```bash
chmod +x .claude/metrics/bin/compare-baseline.sh
```

---

### Skill 1: Baseline Generator

**File:** `.claude/skills/dsit-metrics-baseline/SKILL.md`

```markdown
---
name: baseline
description: Establish baseline metrics for this repository
user-invocable: true
allowed-tools: Bash Read
---

# Baseline Metrics Generator

Establish initial baseline metrics for this repository. Run once per repo.

## Privacy Notice

- ✅ Only analyzes git commit history (already committed)
- ❌ Never accesses file contents or uncommitted changes

## Instructions

1. **Check if baseline already exists**
   ```bash
   if [ -f ".claude/metrics/baseline.json" ]; then
     echo "⚠ Baseline already exists!"
     echo "Existing baseline:"
     cat .claude/metrics/baseline.json | jq .
     read -p "Overwrite? [y/N]: " OVERWRITE
     if [[ ! "$OVERWRITE" =~ ^[Yy]$ ]]; then
       echo "Keeping existing baseline."
       exit 0
     fi
   fi
   ```

2. **Generate baseline**
   ```bash
   BASELINE=$(bash .claude/metrics/bin/analyze-repo.sh)
   ```

3. **Save baseline**
   ```bash
   echo "$BASELINE" > .claude/metrics/baseline.json
   ```

4. **Display results**
   ```
   ✓ Baseline Established
   =====================
   
   Repository Totals (All Time):
     Commits: 1,245
     PRs Merged: 234
     Lines of Code (net): 45,678
     Total Contributors: 12
     Files: 567
   
   Baseline saved to: .claude/metrics/baseline.json
   
   Next steps:
     - Each week, run /dsit-metrics-weekly-update to see changes
     - Email weekly CSV to: metrics@your-org.gov
   ```

5. **Also save CSV format**
   ```bash
   echo "$BASELINE" | jq -r '
     ["baseline", env.DEPT_ID // "unknown", env.USER // "unknown",
      .timestamp, .commits, .prs_merged, .lines_added, .lines_removed,
      .contributors, .files_changed] | @csv
   ' > .claude/metrics/baseline.csv
   ```

## Example Usage

```
User: /baseline
Claude: [analyzes entire repo history, saves baseline]
  
  ✓ Baseline established with 1,245 commits
  Run /dsit-metrics-weekly-update each week to track changes.
```
```

---

### Skill 2: Weekly Update Generator

**File:** `.claude/skills/dsit-metrics-weekly-update/SKILL.md`

```markdown
---
name: weekly-update
description: Generate weekly update report showing changes since baseline
user-invocable: true
allowed-tools: Bash Read
---

# Weekly Update Report Generator

Generate a report showing this week's activity and cumulative changes since baseline.

## Instructions

1. **Check for baseline**
   ```bash
   if [ ! -f ".claude/metrics/baseline.json" ]; then
     echo "ERROR: No baseline found!"
     echo "Run /baseline first to establish initial metrics."
     exit 1
   fi
   ```

2. **Generate update report**
   ```bash
   UPDATE=$(bash .claude/metrics/bin/compare-baseline.sh)
   ```

3. **Display formatted results**
   ```
   Weekly Update: Week Ending 2026-04-21
   ======================================
   
   This Week's Activity:
     Commits: 8
     PRs Merged: 2
     Lines Added: 342
     Lines Removed: 156
     Net Lines: +186
     Active Contributors: 3
     Files Changed: 12
   
   Cumulative Since Baseline (2026-01-15):
     Total New Commits: 89
     Total New PRs: 15
     Net Lines: +4,523
   
   Baseline Reference:
     Started with: 1,245 commits, 234 PRs
   ```

4. **Save as CSV**
   ```bash
   DATE=$(date +%Y-%m-%d)
   
   # CSV format: week_ending,dept,developer,commits_this_week,prs_this_week,lines_added,lines_removed,contributors,files_changed
   echo "$UPDATE" | jq -r '
     [.week_ending, .department_id, .developer,
      .this_week.commits, .this_week.prs,
      .this_week.lines_added, .this_week.lines_removed,
      .this_week.contributors, .this_week.files_changed] | @csv
   ' > .claude/metrics/weekly-$DATE.csv
   
   # Also save full JSON
   echo "$UPDATE" > .claude/metrics/weekly-$DATE.json
   ```

5. **Show instructions**
   ```
   ✓ Weekly Update Generated
   ==========================
   
   Files created:
     - .claude/metrics/weekly-2026-04-21.csv
     - .claude/metrics/weekly-2026-04-21.json
   
   To submit:
     1. Review: cat .claude/metrics/weekly-2026-04-21.csv
     2. Email to: metrics@your-org.gov
        Subject: Weekly Metrics - [Your Department] - 2026-04-21
        Attachment: weekly-2026-04-21.csv
     
     Or upload to portal:
        https://metrics.your-org.gov/upload
   ```

## Example Usage

```
User: /dsit-metrics-weekly-update
Claude: [generates report for past 7 days]
  
  ✓ This week: 8 commits, 2 PRs, +186 lines
  CSV ready: .claude/metrics/weekly-2026-04-21.csv
  Email to metrics@your-org.gov
```
```

---

## CSV Formats

### Baseline CSV

```csv
type,department_id,developer,timestamp,commits,prs_merged,lines_added,lines_removed,contributors,files_changed
baseline,dept-health,jdoe,2026-01-15T10:00:00Z,1245,234,67890,22212,12,567
```

### Weekly Update CSV

```csv
week_ending,department_id,developer,commits_this_week,prs_this_week,lines_added,lines_removed,contributors,files_changed
2026-04-21,dept-health,jdoe,8,2,342,156,3,12
```

---

## Deployment

### Setup Script

**File:** `setup.sh`

```bash
#!/bin/bash
# Claude Code Metrics Toolkit Setup
set -euo pipefail

echo "==================================="
echo "Claude Code Metrics Toolkit Setup"
echo "==================================="
echo

# Check git repo
if ! git rev-parse --git-dir > /dev/null 2>&1; then
  echo "ERROR: Not a git repository"
  exit 1
fi

# Get department ID
read -p "Enter Department ID (e.g., dept-health): " DEPT_ID
if [ -z "$DEPT_ID" ]; then
  echo "ERROR: Department ID required"
  exit 1
fi

# Create directories
echo
echo "Creating directory structure..."
mkdir -p .claude/metrics
mkdir -p .claude/scripts
mkdir -p .claude/skills/{baseline,weekly-update}

# Install scripts
echo "Installing scripts..."
cat > .claude/metrics/bin/analyze-repo.sh <<'SCRIPT1'
#!/bin/bash
# Analyze current repo state
set -euo pipefail

SINCE="${1:-}"

if [ -n "$SINCE" ]; then
  COMMITS=$(git log --no-merges --since="$SINCE" --oneline 2>/dev/null | wc -l | tr -d ' ')
  PRS=$(git log --merges --since="$SINCE" --oneline 2>/dev/null | wc -l | tr -d ' ')
  STATS=$(git log --since="$SINCE" --numstat --format="" 2>/dev/null | awk '{added+=$1; removed+=$2} END {printf "%d|%d", added, removed}')
  LINES_ADDED=$(echo "$STATS" | cut -d'|' -f1)
  LINES_REMOVED=$(echo "$STATS" | cut -d'|' -f2)
  CONTRIBUTORS=$(git log --since="$SINCE" --format='%ae' 2>/dev/null | sort -u | wc -l | tr -d ' ')
  FILES_CHANGED=$(git log --since="$SINCE" --name-only --format="" 2>/dev/null | sort -u | wc -l | tr -d ' ')
else
  COMMITS=$(git log --no-merges --oneline 2>/dev/null | wc -l | tr -d ' ')
  PRS=$(git log --merges --oneline 2>/dev/null | wc -l | tr -d ' ')
  STATS=$(git log --numstat --format="" 2>/dev/null | awk '{added+=$1; removed+=$2} END {printf "%d|%d", added, removed}')
  LINES_ADDED=$(echo "$STATS" | cut -d'|' -f1)
  LINES_REMOVED=$(echo "$STATS" | cut -d'|' -f2)
  CONTRIBUTORS=$(git log --format='%ae' 2>/dev/null | sort -u | wc -l | tr -d ' ')
  FILES_CHANGED=$(git ls-files 2>/dev/null | wc -l | tr -d ' ')
fi

cat <<EOF
{
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "commits": ${COMMITS:-0},
  "prs_merged": ${PRS:-0},
  "lines_added": ${LINES_ADDED:-0},
  "lines_removed": ${LINES_REMOVED:-0},
  "contributors": ${CONTRIBUTORS:-0},
  "files_changed": ${FILES_CHANGED:-0}
}
EOF
SCRIPT1

cat > .claude/metrics/bin/compare-baseline.sh <<'SCRIPT2'
#!/bin/bash
# Calculate changes since baseline
set -euo pipefail

DEPT_ID="${DEPT_ID:-unknown}"
DEVELOPER="${USER:-unknown}"

if [ ! -f ".claude/metrics/baseline.json" ]; then
  echo "ERROR: No baseline found. Run /baseline first."
  exit 1
fi

BASELINE=$(cat .claude/metrics/baseline.json)
WEEKLY=$(bash .claude/metrics/bin/analyze-repo.sh "7 days ago")
CURRENT=$(bash .claude/metrics/bin/analyze-repo.sh)

BASELINE_COMMITS=$(echo "$BASELINE" | jq -r '.commits')
BASELINE_PRS=$(echo "$BASELINE" | jq -r '.prs_merged')
BASELINE_LINES=$(echo "$BASELINE" | jq -r '(.lines_added - .lines_removed)')

WEEK_COMMITS=$(echo "$WEEKLY" | jq -r '.commits')
WEEK_PRS=$(echo "$WEEKLY" | jq -r '.prs_merged')
WEEK_LINES_ADDED=$(echo "$WEEKLY" | jq -r '.lines_added')
WEEK_LINES_REMOVED=$(echo "$WEEKLY" | jq -r '.lines_removed')
WEEK_LINES_NET=$(echo "$WEEKLY" | jq -r '(.lines_added - .lines_removed)')
WEEK_CONTRIBUTORS=$(echo "$WEEKLY" | jq -r '.contributors')
WEEK_FILES=$(echo "$WEEKLY" | jq -r '.files_changed')

CURRENT_COMMITS=$(echo "$CURRENT" | jq -r '.commits')
CURRENT_PRS=$(echo "$CURRENT" | jq -r '.prs_merged')
CURRENT_LINES=$(echo "$CURRENT" | jq -r '(.lines_added - .lines_removed)')

TOTAL_COMMITS_SINCE_BASELINE=$((CURRENT_COMMITS - BASELINE_COMMITS))
TOTAL_PRS_SINCE_BASELINE=$((CURRENT_PRS - BASELINE_PRS))
TOTAL_LINES_SINCE_BASELINE=$((CURRENT_LINES - BASELINE_LINES))

cat <<EOF
{
  "report_type": "weekly_update",
  "department_id": "$DEPT_ID",
  "developer": "$DEVELOPER",
  "week_ending": "$(date +%Y-%m-%d)",
  "baseline": {
    "established": "$(echo "$BASELINE" | jq -r '.timestamp')",
    "commits": $BASELINE_COMMITS,
    "prs": $BASELINE_PRS,
    "lines_net": $BASELINE_LINES
  },
  "this_week": {
    "commits": $WEEK_COMMITS,
    "prs": $WEEK_PRS,
    "lines_added": $WEEK_LINES_ADDED,
    "lines_removed": $WEEK_LINES_REMOVED,
    "lines_net": $WEEK_LINES_NET,
    "contributors": $WEEK_CONTRIBUTORS,
    "files_changed": $WEEK_FILES
  },
  "cumulative_since_baseline": {
    "commits": $TOTAL_COMMITS_SINCE_BASELINE,
    "prs": $TOTAL_PRS_SINCE_BASELINE,
    "lines_net": $TOTAL_LINES_SINCE_BASELINE
  }
}
EOF
SCRIPT2

chmod +x .claude/metrics/bin/*.sh

# Install skills (shortened for brevity - see full versions above)
cat > .claude/skills/dsit-metrics-baseline/SKILL.md <<'SKILL1'
---
name: baseline
description: Establish baseline metrics for this repository
user-invocable: true
allowed-tools: Bash Read
---

# Baseline Metrics Generator

Run once to establish baseline. See full instructions in main spec.

## Instructions

1. Check for existing baseline
2. Run: bash .claude/metrics/bin/analyze-repo.sh
3. Save to: .claude/metrics/baseline.json
4. Display formatted results
5. Save CSV version
SKILL1

cat > .claude/skills/dsit-metrics-weekly-update/SKILL.md <<'SKILL2'
---
name: weekly-update
description: Generate weekly update report
user-invocable: true
allowed-tools: Bash Read
---

# Weekly Update Report Generator

Generate report for past 7 days. See full instructions in main spec.

## Instructions

1. Check for baseline
2. Run: bash .claude/metrics/bin/compare-baseline.sh
3. Display formatted results
4. Save CSV and JSON files
5. Show submission instructions
SKILL2

# Set environment variable
echo
echo "Setting environment variable..."
if ! grep -q "DEPT_ID" ~/.bashrc 2>/dev/null; then
  echo "export DEPT_ID=\"$DEPT_ID\"" >> ~/.bashrc
  echo "  ✓ Added DEPT_ID to ~/.bashrc"
else
  echo "  → DEPT_ID already in ~/.bashrc"
fi

# Add to gitignore
if ! grep -q ".claude/metrics/" .gitignore 2>/dev/null; then
  echo ".claude/metrics/" >> .gitignore
  echo "  ✓ Added .claude/metrics/ to .gitignore"
fi

# Test
echo
echo "Testing installation..."
if bash .claude/metrics/bin/analyze-repo.sh > /tmp/test.json 2>&1; then
  COMMITS=$(jq -r '.commits' /tmp/test.json)
  echo "  ✓ Success! Found $COMMITS commits in repo"
else
  echo "  ⚠ Test failed (may be empty repo)"
fi

# Done
echo
echo "==================================="
echo "✓ Setup Complete!"
echo "==================================="
echo
echo "Next steps:"
echo "  1. Start Claude Code: claude"
echo "  2. Establish baseline: /baseline"
echo "  3. Each week: /dsit-metrics-weekly-update"
echo "  4. Email CSV to: metrics@your-org.gov"
echo
echo "Environment:"
echo "  DEPT_ID=$DEPT_ID"
echo
```

Make executable:
```bash
chmod +x setup.sh
```

---

## Usage Guide for Developers

### First Time Setup

```bash
# 1. Copy toolkit to repo (via USB, download, etc.)
cd /your/repo
bash setup.sh

# 2. Establish baseline
claude
/baseline
# Review output, baseline saved to .claude/metrics/baseline.json
```

### Weekly Routine

```bash
# Each Monday (or whenever convenient)
cd /your/repo
claude
/dsit-metrics-weekly-update

# Review the CSV
cat .claude/metrics/weekly-2026-04-21.csv

# Email it
# To: metrics@your-org.gov
# Subject: Weekly Metrics - Dept Health - 2026-04-21
# Attach: .claude/metrics/weekly-2026-04-21.csv
```

---

## Central Collection (Your Side)

### Simple Email Collection

Developers email CSVs, admin collects:

```bash
# Download all attachments to folder
./collected-csvs/
├── dept-health-jdoe-2026-04-21.csv
├── dept-health-jsmith-2026-04-21.csv
├── dept-defense-bwilson-2026-04-21.csv
└── ...

# Combine into master sheet
cat header.csv collected-csvs/*.csv > all-metrics.csv

# Import to spreadsheet for analysis
```

### Upload Portal (Optional)

Simple static file upload:

```bash
# Developer uploads via web form
curl -F file=@.claude/metrics/weekly-2026-04-21.csv \
     https://metrics.your-org.gov/upload

# Or via shared folder (if network access)
cp .claude/metrics/weekly-2026-04-21.csv /mnt/shared/metrics/
```

---

## Privacy & Compliance

### What Gets Collected

**Baseline (one-time):**
- Total commit count (all time)
- Total PR count (all time)
- Total lines of code (net)
- Contributor count (unique emails)
- File count

**Weekly Update:**
- Commits this week
- PRs this week
- Lines added/removed this week
- Active contributors this week
- Files changed this week

**What NEVER Gets Collected:**
- ❌ Source code or file contents
- ❌ Commit messages
- ❌ Individual author names (count only)
- ❌ File paths or names
- ❌ Uncommitted changes

### Air-Gapped Deployment

For high-security environments:

```bash
# On internet machine: Package toolkit
zip -r metrics-toolkit.zip setup.sh

# Transfer via USB/CD to air-gapped machine
# On air-gapped machine:
unzip metrics-toolkit.zip
cd /secure/repo
bash setup.sh

# Generate reports locally
claude
/baseline
/dsit-metrics-weekly-update

# Transfer CSV out via approved method (USB/CD)
```

---

## Optional: Real-Time Activity Hooks

For departments that want more granular tracking, optional hooks can log activity in real-time.

**Use case:** Track when Claude is actively used (sessions, tool usage) between weekly reports.

### Hook 1: Activity Logger

**File:** `.claude/hooks/log-activity.sh`

```bash
#!/bin/bash
# Log Claude Code activity (optional)
set -euo pipefail

# Opt-out check
if [ "${DSIT_METRICS_DISABLE_HOOKS:-0}" = "1" ]; then
  exit 0
fi

INPUT=$(cat)
TOOL=$(echo "$INPUT" | jq -r '.tool_name // "unknown"')
TIMESTAMP=$(echo "$INPUT" | jq -r '.timestamp // (now | todate)')

# Only log interesting tools
if [[ "$TOOL" =~ ^(Bash|Edit|Write)$ ]]; then
  echo "{\"timestamp\":\"$TIMESTAMP\",\"tool\":\"$TOOL\"}" >> .claude/metrics/activity.jsonl
fi

exit 0
```

**Install:**
```bash
chmod +x .claude/hooks/log-activity.sh

# Enable in settings
cat > .claude/settings.json <<'EOF'
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Bash|Edit|Write",
        "hooks": [
          {
            "type": "command",
            "command": ".claude/hooks/log-activity.sh",
            "async": true,
            "timeout": 1
          }
        ]
      }
    ]
  }
}
EOF
```

**What it logs:**
- Timestamp of each tool use
- Which tool (Bash, Edit, Write)
- Saved to: `.claude/metrics/activity.jsonl`

**Weekly enrichment:**
When running `/dsit-metrics-weekly-update`, can include activity stats:

```bash
# Count tool uses this week
BASH_COUNT=$(grep -c '"tool":"Bash"' .claude/metrics/activity.jsonl || echo 0)
EDIT_COUNT=$(grep -c '"tool":"Edit"' .claude/metrics/activity.jsonl || echo 0)
```

### Hook 2: Test Run Tracker

**File:** `.claude/hooks/track-tests.sh`

```bash
#!/bin/bash
# Track when tests are run (optional)
set -euo pipefail

INPUT=$(cat)
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // ""')

# Only track test commands
if [[ ! "$COMMAND" =~ (npm test|pytest|go test|mvn test) ]]; then
  exit 0
fi

TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)
echo "{\"timestamp\":\"$TIMESTAMP\",\"command\":\"test\"}" >> .claude/metrics/tests.jsonl

exit 0
```

**Install:**
```bash
chmod +x .claude/hooks/track-tests.sh

# Add to settings.json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {
            "type": "command",
            "if": "Bash(npm test|pytest|go test|mvn test)",
            "command": ".claude/hooks/track-tests.sh",
            "async": true
          }
        ]
      }
    ]
  }
}
```

### Hook 3: Session Tracker

**File:** `.claude/hooks/track-session.sh`

```bash
#!/bin/bash
# Track Claude Code session start/end (optional)
set -euo pipefail

INPUT=$(cat)
EVENT=$(echo "$INPUT" | jq -r '.hook_event_name')
TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)

if [ "$EVENT" = "SessionStart" ]; then
  echo "{\"timestamp\":\"$TIMESTAMP\",\"event\":\"start\"}" >> .claude/metrics/sessions.jsonl
elif [ "$EVENT" = "SessionEnd" ]; then
  echo "{\"timestamp\":\"$TIMESTAMP\",\"event\":\"end\"}" >> .claude/metrics/sessions.jsonl
fi

exit 0
```

**Install:**
```bash
chmod +x .claude/hooks/track-session.sh

# Add to settings.json
{
  "hooks": {
    "SessionStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": ".claude/hooks/track-session.sh",
            "async": true
          }
        ]
      }
    ],
    "SessionEnd": [
      {
        "hooks": [
          {
            "type": "command",
            "command": ".claude/hooks/track-session.sh",
            "async": true
          }
        ]
      }
    ]
  }
}
```

### Enhanced Weekly Update with Hook Data

**Modified:** `.claude/skills/dsit-metrics-weekly-update/SKILL.md`

Add this section to the skill instructions:

```markdown
6. **Include activity data (if hooks enabled)**
   ```bash
   # Check for activity logs
   if [ -f ".claude/metrics/activity.jsonl" ]; then
     WEEK_START=$(date -d '7 days ago' +%s)
     TOOL_USES=$(awk -v start=$WEEK_START '
       {
         match($0, /"timestamp":"([^"]+)"/, ts)
         if (mktime(gensub(/[-:]/, " ", "g", gensub(/T/, " ", 1, substr(ts[1], 1, 19)))) >= start) {
           count++
         }
       } END {print count}
     ' .claude/metrics/activity.jsonl)
     
     # Add to report
     echo "Tool Uses This Week: $TOOL_USES"
   fi
   
   # Check for test runs
   if [ -f ".claude/metrics/tests.jsonl" ]; then
     WEEK_START=$(date -d '7 days ago' +%s)
     TEST_RUNS=$(awk -v start=$WEEK_START '
       {
         match($0, /"timestamp":"([^"]+)"/, ts)
         if (mktime(gensub(/[-:]/, " ", "g", gensub(/T/, " ", 1, substr(ts[1], 1, 19)))) >= start) {
           count++
         }
       } END {print count}
     ' .claude/metrics/tests.jsonl)
     
     echo "Test Runs This Week: $TEST_RUNS"
   fi
   
   # Check for sessions
   if [ -f ".claude/metrics/sessions.jsonl" ]; then
     WEEK_START=$(date -d '7 days ago' +%s)
     SESSIONS=$(awk -v start=$WEEK_START '
       /"event":"start"/ {
         match($0, /"timestamp":"([^"]+)"/, ts)
         if (mktime(gensub(/[-:]/, " ", "g", gensub(/T/, " ", 1, substr(ts[1], 1, 19)))) >= start) {
           count++
         }
       } END {print count}
     ' .claude/metrics/sessions.jsonl)
     
     echo "Claude Sessions This Week: $SESSIONS"
   fi
   ```
```

### Hook Installation Script

**File:** `install-hooks.sh`

```bash
#!/bin/bash
# Install optional activity tracking hooks
set -euo pipefail

echo "Optional Activity Tracking Hooks"
echo "================================="
echo
echo "These hooks log Claude Code usage in real-time."
echo "Data is stored locally in .claude/metrics/ and included in weekly reports."
echo
echo "Available hooks:"
echo "  1) Activity Logger - Track tool usage (Bash, Edit, Write)"
echo "  2) Test Tracker - Track when tests are run"
echo "  3) Session Tracker - Track Claude Code sessions"
echo "  4) All of the above"
echo "  5) None (skip)"
echo

read -p "Select [1-5]: " CHOICE

mkdir -p .claude/hooks

case $CHOICE in
  1|4)
    echo "Installing activity logger..."
    cat > .claude/hooks/log-activity.sh <<'HOOK'
#!/bin/bash
set -euo pipefail
if [ "${DSIT_METRICS_DISABLE_HOOKS:-0}" = "1" ]; then exit 0; fi
INPUT=$(cat)
TOOL=$(echo "$INPUT" | jq -r '.tool_name // "unknown"')
TIMESTAMP=$(echo "$INPUT" | jq -r '.timestamp // (now | todate)')
if [[ "$TOOL" =~ ^(Bash|Edit|Write)$ ]]; then
  echo "{\"timestamp\":\"$TIMESTAMP\",\"tool\":\"$TOOL\"}" >> .claude/metrics/activity.jsonl
fi
exit 0
HOOK
    chmod +x .claude/hooks/log-activity.sh
    ;;
esac

case $CHOICE in
  2|4)
    echo "Installing test tracker..."
    cat > .claude/hooks/track-tests.sh <<'HOOK'
#!/bin/bash
set -euo pipefail
INPUT=$(cat)
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // ""')
if [[ ! "$COMMAND" =~ (npm test|pytest|go test|mvn test) ]]; then exit 0; fi
TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)
echo "{\"timestamp\":\"$TIMESTAMP\",\"command\":\"test\"}" >> .claude/metrics/tests.jsonl
exit 0
HOOK
    chmod +x .claude/hooks/track-tests.sh
    ;;
esac

case $CHOICE in
  3|4)
    echo "Installing session tracker..."
    cat > .claude/hooks/track-session.sh <<'HOOK'
#!/bin/bash
set -euo pipefail
INPUT=$(cat)
EVENT=$(echo "$INPUT" | jq -r '.hook_event_name')
TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)
if [ "$EVENT" = "SessionStart" ]; then
  echo "{\"timestamp\":\"$TIMESTAMP\",\"event\":\"start\"}" >> .claude/metrics/sessions.jsonl
elif [ "$EVENT" = "SessionEnd" ]; then
  echo "{\"timestamp\":\"$TIMESTAMP\",\"event\":\"end\"}" >> .claude/metrics/sessions.jsonl
fi
exit 0
HOOK
    chmod +x .claude/hooks/track-session.sh
    ;;
esac

if [ "$CHOICE" != "5" ]; then
  echo
  echo "Creating hook configuration..."
  cat > .claude/settings.json <<'EOF'
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Bash|Edit|Write",
        "hooks": [
          {
            "type": "command",
            "command": ".claude/hooks/log-activity.sh",
            "async": true,
            "timeout": 1
          },
          {
            "type": "command",
            "if": "Bash(npm test|pytest|go test|mvn test)",
            "command": ".claude/hooks/track-tests.sh",
            "async": true,
            "timeout": 1
          }
        ]
      }
    ],
    "SessionStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": ".claude/hooks/track-session.sh",
            "async": true
          }
        ]
      }
    ],
    "SessionEnd": [
      {
        "hooks": [
          {
            "type": "command",
            "command": ".claude/hooks/track-session.sh",
            "async": true
          }
        ]
      }
    ]
  }
}
EOF

  echo
  echo "✓ Hooks installed!"
  echo
  echo "Activity will be logged to:"
  echo "  - .claude/metrics/activity.jsonl"
  echo "  - .claude/metrics/tests.jsonl"
  echo "  - .claude/metrics/sessions.jsonl"
  echo
  echo "To disable, set: export DSIT_METRICS_DISABLE_HOOKS=1"
  echo "Or remove: .claude/settings.json"
else
  echo "No hooks installed."
fi
```

### Hook Benefits

**With hooks enabled, weekly reports include:**
- Tool usage count (how many times Bash/Edit/Write used)
- Test run frequency
- Session count (how often Claude Code used)

**Enhanced CSV format:**
```csv
week_ending,dept,developer,commits,prs,lines_added,lines_removed,contributors,files_changed,tool_uses,test_runs,sessions
2026-04-21,dept-health,jdoe,8,2,342,156,3,12,145,8,12
```

### Privacy Note for Hooks

Hooks log:
- ✅ Timestamps
- ✅ Tool names (Bash, Edit, Write)
- ✅ Event types (session start/end)

Hooks NEVER log:
- ❌ Command contents
- ❌ File paths
- ❌ File contents
- ❌ Tool output

All hook data stays in `.claude/metrics/` (local only, gitignored).

---

## FAQ

**Q: Do I need to run /baseline every week?**  
A: No. Only once per repo. Then just `/dsit-metrics-weekly-update` each week.

**Q: What if I forget to run it one week?**  
A: No problem. The next `/dsit-metrics-weekly-update` will show the combined changes.

**Q: Can multiple developers on same repo each generate metrics?**  
A: Yes! Each developer runs their own baseline + updates. Combines to show total team activity.

**Q: What if someone force-pushes and rewrites history?**  
A: Metrics may show negative values. This is fine - it indicates history changed.

**Q: Does this work with monorepos?**  
A: Yes. Analyzes the entire repo as one unit.

**Q: Can we track specific subdirectories only?**  
A: Yes, modify the scripts to add `-- path/to/subdir` to git commands.

---

## Summary

**This toolkit provides:**
- ✅ One-time baseline establishment
- ✅ Weekly delta reports (changes only)
- ✅ Manual developer-controlled submission
- ✅ No automatic uploads or network calls
- ✅ Privacy-safe (git log only, no file contents)
- ✅ Works offline/air-gapped

**Workflow:**
1. Developer installs toolkit (2 min)
2. Developer runs `/baseline` once
3. Each week: `/dsit-metrics-weekly-update` → email CSV
4. Your team aggregates CSVs into master sheet

**What you get:**
- Baseline metrics per repo/developer
- Weekly activity deltas
- Cumulative progress since baseline
- Simple CSVs for analysis

---

**Document Version:** 1.0  
**Contact:** metrics-team@your-org.gov
