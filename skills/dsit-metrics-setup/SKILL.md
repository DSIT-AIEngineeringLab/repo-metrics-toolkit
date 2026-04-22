---
name: dsit-metrics-setup
description: Install optional Claude Code activity tracking hooks in the current project for richer weekly reports.
when_to_use: When a developer wants to track tool usage, test runs, and session activity in this project.
user-invocable: true
allowed-tools: Bash Read Write
---

# DSIT Metrics Setup — Activity Hooks

Install optional Claude Code hooks that track tool usage, test runs, and session activity. Data enriches /dsit-metrics-weekly-update reports.

## Privacy Notice

Hooks log ONLY:
- Timestamps
- Tool names (Bash, Edit, Write)
- Event types (session start/end, test)

Hooks NEVER log: command contents, file paths, file contents, or tool output.

## Instructions

1. **Create hooks directory and write hook scripts**:

   ```bash
   mkdir -p .claude/hooks .claude/metrics
   ```

   Write log-activity.sh:
   ```bash
   cat > .claude/hooks/log-activity.sh << 'HOOK'
   #!/bin/bash
   set -euo pipefail
   if [ "${DSIT_METRICS_DISABLE_HOOKS:-0}" = "1" ]; then exit 0; fi
   INPUT=$(cat)
   TOOL=$(echo "$INPUT" | grep -o '"tool_name":"[^"]*"' | sed 's/"tool_name":"//;s/"//' || true)
   if [ -z "$TOOL" ]; then exit 0; fi
   case "$TOOL" in Bash|Edit|Write) ;; *) exit 0 ;; esac
   TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)
   printf '{"timestamp":"%s","tool":"%s"}\n' "$TS" "$TOOL" >> .claude/metrics/activity.jsonl
   exit 0
   HOOK
   chmod +x .claude/hooks/log-activity.sh
   ```

   Write track-tests.sh:
   ```bash
   cat > .claude/hooks/track-tests.sh << 'HOOK'
   #!/bin/bash
   set -euo pipefail
   if [ "${DSIT_METRICS_DISABLE_HOOKS:-0}" = "1" ]; then exit 0; fi
   INPUT=$(cat)
   CMD=$(echo "$INPUT" | grep -o '"command":"[^"]*"' | sed 's/"command":"//;s/"//' || true)
   if [ -z "$CMD" ]; then exit 0; fi
   case "$CMD" in *"npm test"*|*pytest*|*"go test"*|*"mvn test"*) ;; *) exit 0 ;; esac
   TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)
   printf '{"timestamp":"%s","command":"test"}\n' "$TS" >> .claude/metrics/tests.jsonl
   exit 0
   HOOK
   chmod +x .claude/hooks/track-tests.sh
   ```

   Write track-session.sh:
   ```bash
   cat > .claude/hooks/track-session.sh << 'HOOK'
   #!/bin/bash
   set -euo pipefail
   if [ "${DSIT_METRICS_DISABLE_HOOKS:-0}" = "1" ]; then exit 0; fi
   INPUT=$(cat)
   EVENT=$(echo "$INPUT" | grep -o '"hook_event_name":"[^"]*"' | sed 's/"hook_event_name":"//;s/"//' || true)
   TS=$(date -u +%Y-%m-%dT%H:%M:%SZ)
   case "$EVENT" in
     SessionStart) printf '{"timestamp":"%s","event":"start"}\n' "$TS" >> .claude/metrics/sessions.jsonl ;;
     SessionEnd) printf '{"timestamp":"%s","event":"end"}\n' "$TS" >> .claude/metrics/sessions.jsonl ;;
   esac
   exit 0
   HOOK
   chmod +x .claude/hooks/track-session.sh
   ```

2. **Configure hooks in settings.json**: Read existing `.claude/settings.json` if present. Merge the hooks configuration. Write the updated file.

   The hooks configuration should be:
   ```json
   {
     "hooks": {
       "PostToolUse": [
         {
           "matcher": "Bash|Edit|Write",
           "hooks": [
             { "type": "command", "command": ".claude/hooks/log-activity.sh", "async": true, "timeout": 30 },
             { "type": "command", "command": ".claude/hooks/track-tests.sh", "async": true, "timeout": 30 }
           ]
         }
       ],
       "SessionStart": [
         { "hooks": [{ "type": "command", "command": ".claude/hooks/track-session.sh", "async": true, "timeout": 30 }] }
       ],
       "SessionEnd": [
         { "hooks": [{ "type": "command", "command": ".claude/hooks/track-session.sh", "async": true, "timeout": 30 }] }
       ]
     }
   }
   ```

   If `.claude/settings.json` already exists with other settings, preserve those and merge the hooks section.

3. **Inject CLAUDE.md metrics context** (if not already present):

   Check if CLAUDE.md exists and whether it already contains a metrics section using `grep -qF "DSIT Metrics Toolkit" CLAUDE.md 2>/dev/null`. If NOT found, append:

   ```markdown
   ## DSIT Metrics Toolkit

   This project has the DSIT Metrics Toolkit installed.
   - Run `/dsit-metrics-baseline` to establish or refresh baseline metrics
   - Run `/dsit-metrics-weekly-update` to generate a weekly report
   - Run `/dsit-metrics-report` for a formatted summary with trends
   - Run `/dsit-metrics-health` for a repo health score
   - Metrics data is in `.claude/metrics/` (gitignored, local only)
   ```

4. **Display summary**:
   ```
   DSIT Metrics Setup Complete
   ===========================

   Hooks installed:
     .claude/hooks/log-activity.sh  — tracks Bash/Edit/Write tool usage
     .claude/hooks/track-tests.sh   — tracks test command runs
     .claude/hooks/track-session.sh — tracks session start/end

   Configuration:
     .claude/settings.json updated with hook config

   CLAUDE.md:
     Metrics context section added

   To disable all hooks:
     export DSIT_METRICS_DISABLE_HOOKS=1

   Hook data will enrich /dsit-metrics-weekly-update reports automatically.
   ```
