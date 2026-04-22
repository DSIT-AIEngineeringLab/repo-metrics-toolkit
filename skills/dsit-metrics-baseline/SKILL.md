---
name: dsit-metrics-baseline
description: Establish baseline metrics for this repository by analyzing entire git commit history. Run once per repo.
when_to_use: When a developer wants to start tracking metrics, set up a baseline, or reset their baseline snapshot.
user-invocable: true
allowed-tools: Bash Read Write
---

# Baseline Metrics Generator

Establish a baseline snapshot of the current repo state. Uses fast read-only git commands — does NOT scan full commit history. Safe to run on any working copy. Self-bootstraps all required scripts on first run.

## Safety

- All git commands are read-only (git log, git ls-files, git rev-list, git branch, git tag)
- Never runs git checkout, switch, stash, fetch, pull, reset, clean, or any write command
- Warns if rebase, merge, or cherry-pick is in progress
- Only writes to .claude/ directory — never modifies project source files
- Asks before modifying .gitignore

## Privacy

- Only analyzes git commit metadata (aggregate counts only)
- Never accesses file contents, commit messages, or uncommitted changes
- Author emails are counted for contributor totals but never stored

## Instructions

1. **Self-bootstrap if needed**: Check if `.claude/metrics/bin/analyze-repo.sh` exists. If it does not exist, bootstrap everything:

   ```bash
   mkdir -p .claude/metrics/bin .claude/metrics .claude/metrics/history
   ```

   Write `.claude/metrics/bin/analyze-repo.sh` — the script must:
   - Accept optional SINCE argument (e.g., "7 days ago")
   - Use a helper function `git_log_since()` that adds `"--since=$SINCE"` (properly quoted) when SINCE is set
   - Output 22 key=value pairs: TIMESTAMP, COMMITS (non-merge), PRS (merge commits), LINES_ADDED, LINES_REMOVED, CONTRIBUTORS, FILES_CHANGED, COMMITS_SMALL (<=10 lines), COMMITS_MEDIUM (<=100), COMMITS_LARGE (>100), MEDIAN_COMMIT_SIZE, FREQ_PATTERN (commits per day Mon-Sun pipe-separated), BUSIEST_DAY_NAME, AVG_HOURS_BETWEEN (commits), FIRST_TIME_CONTRIBUTORS (new authors in period vs before), FILE_TYPES (top 5 extensions colon-count pipe-separated), BRANCH_COUNT, LOCAL_BRANCH_COUNT, NEWEST_BRANCHES (top 3 comma-separated), TOTAL_TAGS, RECENT_TAGS, CONFLICT_RATIO
   - Use only git + bash + awk + sort + wc — no jq
   - Handle empty repos (all zeros), binary files in numstat (skip "-" entries)
   - Use `set -eu` (no pipefail — needs to handle empty git output in pipes)
   - Start with `git rev-parse --is-inside-work-tree` check
   - String values must be quoted in output: `TIMESTAMP="..."`, `BUSIEST_DAY_NAME="..."`, etc.
   - Numeric values unquoted: `COMMITS=42`
   - For shortstat parsing, iterate fields and check if next field matches /insertion/ or /deletion/ (POSIX awk compatible)
   - For commit frequency, use `--date=format:'%u'` (1=Mon through 7=Sun)
   - For first-time contributors, use `comm -23` between period authors and pre-period authors
   - `chmod +x` after creation

   Write `.claude/metrics/bin/compare-baseline.sh` — the script must:
   - Parse `.claude/metrics/baseline.env` safely using `while IFS='=' read -r key value` (NOT eval or source — security requirement)
   - Run analyze-repo.sh twice: once with "7 days ago" (weekly) and once with no args (current totals)
   - Parse outputs via temp file + while-read loop (NOT eval)
   - Calculate cumulative deltas: CUM_COMMITS = current - baseline
   - Output all weekly metrics (WEEK_*), repo state (BRANCH_COUNT, etc.), cumulative (CUM_*), and baseline reference
   - Use `set -euo pipefail`, start with git repo check, clean up temp file with trap
   - `chmod +x` after creation

   Add `.claude/metrics/` to .gitignore if not already present. **Ask the user before modifying .gitignore** — show them what will be added and let them confirm. If they decline, warn that metrics files may show up in `git status` but proceed anyway.
   ```bash
   grep -qF '.claude/metrics/' .gitignore 2>/dev/null || echo '.claude/metrics/' >> .gitignore
   ```

2. **Check if baseline already exists**:
   If `.claude/metrics/baseline.env` exists, display its contents and ask the user if they want to overwrite. If they decline, stop.

3. **Generate baseline**:
   ```bash
   bash .claude/metrics/bin/analyze-repo.sh > .claude/metrics/baseline.env
   ```
   Then read the file to get the values for display and CSV.

4. **Save CSV with header row**: Use the same column schema as weekly CSVs for consistency. The baseline CSV header must be:
   ```
   report_type,date,developer,commits,prs,lines_added,lines_removed,net_lines,contributors,files,commits_small,commits_medium,commits_large,median_commit_size,busiest_day,avg_hours_between,first_time_contributors,file_types,recent_tags,conflict_ratio,branches,local_branches,total_tags
   ```
   - `report_type` = "baseline"
   - `date` = the TIMESTAMP value
   - `net_lines` = LINES_ADDED - LINES_REMOVED
   - `first_time_contributors` = 0 (not applicable for baseline)
   - `file_types` must be wrapped in double quotes since it contains pipe characters
   - `recent_tags` = same as total_tags for baseline
   - Write header + data row to `.claude/metrics/baseline.csv`

5. **Display results** showing all key metrics: commits, PRs, lines added/removed/net, contributors, files, commit size breakdown, busiest day, avg hours between commits, file types, branches, tags.

6. Show next steps: run `/dsit-metrics-weekly-update` each week, email CSV to metrics team.
