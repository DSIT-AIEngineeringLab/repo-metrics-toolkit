# Claude Code Metrics Toolkit

Local-only git metrics for Claude Code. Baseline your repo, track weekly changes, export CSVs.

**Requires**: git, bash. Nothing else.

## Install

From this repo in Claude Code:
```
/metrics-install
```
Copies skills to `~/.claude/skills/` — available in every project.

## Use

```
/baseline              # once per repo — snapshots current state (< 1 second)
/weekly-update         # weekly — generates CSV delta report
```

### Advanced

```
/metrics-report        # markdown summary with trend sparklines
/metrics-health        # repo health score (0-100)
/metrics-compare       # compare two time periods or branches
/metrics-export        # consolidate all history into one file
/metrics-desktop       # copy everything to ~/Desktop for sharing
/metrics-setup         # install optional activity tracking hooks
```

## What it measures

**Baseline** (instant — uses `git rev-list --count`, no history scan):
commits, PRs, contributors, files, file types, branches, tags

**Weekly** (scans last 7 days only):
commits, PRs, lines added/removed, contributors, files changed, commit size distribution, busiest day, avg hours between commits, first-time contributors, file types, tags, conflict ratio

## Safety

- All git commands are **read-only** — no checkout, fetch, stash, reset, or write operations
- Warns if rebase, merge, or cherry-pick is in progress
- Only writes to `.claude/` directory — never modifies project source files
- Asks before touching `.gitignore`
- Safe to run on your active working copy

## Privacy

Everything stays in `.claude/metrics/` (gitignored). Never reads file contents, commit messages, or author names. Zero network calls. You decide when to share by manually emailing the CSV.

Optional hooks track tool usage timestamps only — disable with `export DISABLE_ACTIVITY_LOG=1`.

## CSV schema

Both baseline and weekly use the same 23-column header so they stack for export:

```
report_type,date,developer,commits,prs,lines_added,lines_removed,net_lines,
contributors,files,commits_small,commits_medium,commits_large,median_commit_size,
busiest_day,avg_hours_between,first_time_contributors,file_types,recent_tags,
conflict_ratio,branches,local_branches,total_tags
```
