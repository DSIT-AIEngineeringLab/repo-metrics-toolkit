---
name: dsit-metrics-compare
description: Compare repository metrics between two time periods or two branches side by side.
when_to_use: When a developer wants to compare activity across sprints, releases, or branches.
argument-hint: "last 7 days vs last 14 days" or "main vs feature-branch"
user-invocable: true
allowed-tools: Bash Read Write
---

# Metrics Compare

Compare repository metrics between two time periods or two branches. Highlights significant differences (>20% delta).

## Instructions

**Self-bootstrap**: If `.claude/metrics/bin/analyze-repo.sh` does not exist, run the full bootstrap from the `/dsit-metrics-baseline` skill first (create dirs, write scripts, chmod +x).

The user should provide arguments after `/metrics-compare`. Parse the input to determine comparison mode:

**Date comparison**: Two date ranges like "last 7 days vs last 14-7 days" or specific dates.
**Branch comparison**: Two branch names like "main vs feature-branch".

### Date Comparison Mode

1. **Parse date arguments**: Extract two time periods from user input. Default to "this week vs last week" if no arguments.

2. **Run analysis for each period**:
   ```bash
   eval "$(bash .claude/metrics/bin/analyze-repo.sh "7 days ago")"
   PERIOD1_COMMITS=$COMMITS; PERIOD1_PRS=$PRS
   PERIOD1_ADDED=$LINES_ADDED; PERIOD1_REMOVED=$LINES_REMOVED
   PERIOD1_CONTRIBUTORS=$CONTRIBUTORS; PERIOD1_FILES=$FILES_CHANGED

   eval "$(bash .claude/metrics/bin/analyze-repo.sh "14 days ago")"
   PERIOD2_COMMITS=$((COMMITS - PERIOD1_COMMITS))
   # ... compute period 2 as the delta between 14-day and 7-day windows
   ```

3. **Display comparison table** with both periods side by side and percent change. Highlight rows where the change exceeds 20%.

### Branch Comparison Mode

1. **Verify both branches exist**:
   ```bash
   git rev-parse --verify branch1 2>/dev/null
   git rev-parse --verify branch2 2>/dev/null
   ```

2. **Compute diff between branches**:
   ```bash
   # Commits unique to branch2 since divergence from branch1
   COMMITS=$(git log branch1..branch2 --no-merges --oneline | wc -l | tr -d ' ')
   # Lines changed between branches
   STATS=$(git diff --stat branch1...branch2 | tail -1)
   ```

3. **Display branch comparison** showing what branch2 has that branch1 doesn't.

### Output Format

```
Metrics Comparison
==================

| Metric | Period A | Period B | Change | |
|--------|----------|----------|--------|--|
| Commits | 12 | 8 | -33% | !! |
| PRs | 3 | 3 | 0% | |
| Lines Added | 500 | 200 | -60% | !! |
| Contributors | 4 | 2 | -50% | !! |

!! = change exceeds 20%
```
