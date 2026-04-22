# Contract: /baseline Skill

**Type**: Claude Code user-invocable skill
**Invocation**: `/baseline`
**Allowed tools**: Bash, Read, Write

## Self-Bootstrap (first run)

If `.claude/metrics/bin/analyze-repo.sh` does not exist:
1. Create `.claude/metrics/bin/` and `.claude/metrics/` directories
2. Write `analyze-repo.sh` and `compare-baseline.sh` from embedded heredocs
3. `chmod +x .claude/metrics/bin/*.sh`
4. Append `.claude/metrics/` to `.gitignore` if not present

## Behavior

1. Check for existing `.claude/metrics/baseline.env` — warn + confirm overwrite if exists
2. Run `bash .claude/metrics/bin/analyze-repo.sh` (no args = full history)
3. Save output to `.claude/metrics/baseline.env`
4. Generate `baseline.csv` with header via echo/printf
5. Copy to `.claude/metrics/history/` for trend tracking
6. Display formatted results and next steps

## Output

**Files**: `baseline.env`, `baseline.csv`
**Exit**: Error if not a git repo or scripts fail

## Error Handling

| Condition | Behavior |
|-----------|----------|
| Not a git repo | Error message |
| Empty repo | Succeed with all zeros |
| Existing baseline | Warn, ask to overwrite |
