---
name: metrics-install
description: Install the Claude Code Metrics Toolkit globally so all skills are available in every project.
when_to_use: When first setting up the toolkit or updating to a new version. Run from the toolkit repo root.
user-invocable: true
allowed-tools: Bash Read Write
---

# Metrics Toolkit Global Installer

Copies all toolkit skills to ~/.claude/skills/ so they're available in every project. Run this once from the toolkit repository.

## Instructions

1. **Detect toolkit repo root**: Find where this skill is being invoked from. The toolkit repo should contain a `skills/` directory with skill subdirectories.

   ```bash
   # Check we're in the toolkit repo
   if [ ! -d "skills/baseline" ] || [ ! -d "skills/weekly-update" ]; then
     echo "ERROR: Run this from the metrics toolkit repo root."
     echo "Expected to find skills/baseline/ and skills/weekly-update/ directories."
   fi
   ```
   If not in the toolkit repo, error and stop.

2. **Copy skills to global location**:
   ```bash
   mkdir -p ~/.claude/skills
   for skill in baseline weekly-update metrics-setup metrics-report metrics-health metrics-compare metrics-export metrics-desktop; do
     if [ -d "skills/$skill" ]; then
       mkdir -p ~/.claude/skills/$skill
       cp skills/$skill/SKILL.md ~/.claude/skills/$skill/SKILL.md
       echo "  Installed: /$skill"
     fi
   done
   ```
   Do NOT copy metrics-install itself — it's only needed once from the source repo.

3. **Display summary**:
   ```
   Metrics Toolkit Installed
   =========================

   Skills installed to ~/.claude/skills/:
     /baseline        — Establish baseline metrics for any repo
     /weekly-update   — Generate weekly delta reports
     /metrics-setup   — Install optional activity hooks
     /metrics-report  — Formatted markdown summary with trends
     /metrics-health  — Repo health score (0-100)
     /metrics-compare — Compare time periods or branches
     /metrics-export  — Export all historical data
     /metrics-desktop — Copy metrics to Desktop for sharing

   Usage:
     1. Open any git repo in Claude Code
     2. Run /baseline to establish initial metrics
     3. Run /weekly-update each week

   Optional:
     Run /metrics-setup in any project to install activity tracking hooks
   ```
