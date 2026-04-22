---
name: dsit-metrics-install
description: Install the DSIT Metrics Toolkit globally so all skills are available in every project.
when_to_use: When first setting up the toolkit or updating to a new version. Run from the toolkit repo root.
user-invocable: true
allowed-tools: Bash Read Write
---

# DSIT Metrics Toolkit Global Installer

Copies all toolkit skills to ~/.claude/skills/ so they're available in every project. Run this once from the toolkit repository.

## Instructions

1. **Detect toolkit repo root**: Find where this skill is being invoked from. The toolkit repo should contain a `skills/` directory with skill subdirectories.

   ```bash
   # Check we're in the toolkit repo
   if [ ! -d "skills/dsit-metrics-baseline" ] || [ ! -d "skills/dsit-metrics-weekly-update" ]; then
     echo "ERROR: Run this from the metrics toolkit repo root."
     echo "Expected to find skills/dsit-metrics-baseline/ and skills/dsit-metrics-weekly-update/ directories."
   fi
   ```
   If not in the toolkit repo, error and stop.

2. **Copy skills to global location**:
   ```bash
   mkdir -p ~/.claude/skills
   for skill in dsit-metrics-baseline dsit-metrics-weekly-update dsit-metrics-setup dsit-metrics-report dsit-metrics-health dsit-metrics-compare dsit-metrics-export dsit-metrics-desktop; do
     if [ -d "skills/$skill" ]; then
       mkdir -p ~/.claude/skills/$skill
       cp skills/$skill/SKILL.md ~/.claude/skills/$skill/SKILL.md
       echo "  Installed: /$skill"
     fi
   done
   ```
   Do NOT copy dsit-metrics-install itself — it's only needed once from the source repo.

3. **Display summary**:
   ```
   DSIT Metrics Toolkit Installed
   ==============================

   Skills installed to ~/.claude/skills/:
     /dsit-metrics-baseline        — Establish baseline metrics for any repo
     /dsit-metrics-weekly-update   — Generate weekly delta reports
     /dsit-metrics-setup           — Install optional activity hooks
     /dsit-metrics-report          — Formatted markdown summary with trends
     /dsit-metrics-health          — Repo health score (0-100)
     /dsit-metrics-compare         — Compare time periods or branches
     /dsit-metrics-export          — Export all historical data
     /dsit-metrics-desktop         — Copy metrics to Desktop for sharing

   Usage:
     1. Open any git repo in Claude Code
     2. Run /dsit-metrics-baseline to establish initial metrics
     3. Run /dsit-metrics-weekly-update each week

   Optional:
     Run /dsit-metrics-setup in any project to install activity tracking hooks
   ```
