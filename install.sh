#!/bin/bash
set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

if [ ! -d "$SCRIPT_DIR/skills/dsit-metrics-baseline" ] || [ ! -d "$SCRIPT_DIR/skills/dsit-metrics-weekly-update" ]; then
  echo "ERROR: Run this from the metrics toolkit repo root." >&2
  echo "Expected to find skills/dsit-metrics-baseline/ and skills/dsit-metrics-weekly-update/" >&2
  exit 1
fi

mkdir -p ~/.claude/skills

INSTALLED=0
for skill in dsit-metrics-baseline dsit-metrics-weekly-update dsit-metrics-setup dsit-metrics-report dsit-metrics-health dsit-metrics-compare dsit-metrics-export dsit-metrics-desktop dsit-metrics-install; do
  if [ -d "$SCRIPT_DIR/skills/$skill" ]; then
    mkdir -p ~/.claude/skills/$skill
    cp "$SCRIPT_DIR/skills/$skill/SKILL.md" ~/.claude/skills/$skill/SKILL.md
    echo "  Installed: /$skill"
    INSTALLED=$((INSTALLED + 1))
  fi
done

echo ""
echo "DSIT Metrics Toolkit — $INSTALLED skills installed to ~/.claude/skills/"
echo ""
echo "Usage:"
echo "  1. Open any git repo in Claude Code"
echo "  2. Run /dsit-metrics-baseline to establish initial metrics"
echo "  3. Run /dsit-metrics-weekly-update each week"
echo ""
echo "Optional:"
echo "  Run /dsit-metrics-setup in any project to install activity tracking hooks"
