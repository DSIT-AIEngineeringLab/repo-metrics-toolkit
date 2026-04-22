# DSIT Metrics Toolkit

Local-only git metrics for Claude Code. Baseline your repo, track weekly changes, export CSVs.

**Requires**: git, bash. Nothing else.

## Install

```bash
git clone <repo-url> && cd metrics
bash install.sh
```

This copies skills to `~/.claude/skills/` — available in every project.

Alternatively, from this repo in Claude Code: `/dsit-metrics-install`

## Use

```
/dsit-metrics-baseline              # once per repo — snapshots current state (< 1 second)
/dsit-metrics-weekly-update         # weekly — generates CSV delta report
```

### Advanced

```
/dsit-metrics-report        # markdown summary with trend sparklines
/dsit-metrics-health        # repo health score (0-100)
/dsit-metrics-compare       # compare two time periods or branches
/dsit-metrics-export        # consolidate all history into one file
/dsit-metrics-desktop       # copy everything to ~/Desktop for sharing
/dsit-metrics-setup         # install optional activity tracking hooks
```

## What it measures

**Baseline** (instant — uses `git rev-list --count`, no history scan):
commits, PRs, contributors, files, file types, branches, tags

**Weekly** (scans last 7 days only):
commits, PRs, lines added/removed, contributors, files changed, commit size distribution, busiest day, avg hours between commits, first-time contributors, file types, tags, conflict ratio

## Measuring AI impact

This toolkit is designed for before/after comparison. Run `/dsit-metrics-baseline` the week before deploying AI tools, then `/dsit-metrics-weekly-update` each week after.

### What the metrics tell you

| Metric | Signal | AI impact indicator |
|--------|--------|---------------------|
| Commits/week | Development velocity | Shipping more frequently? |
| Lines added/removed | Code throughput | More code being produced? |
| Commit size distribution | Work granularity | AI-assisted work tends toward more, smaller commits |
| Avg hours between commits | Flow continuity | Shorter gaps = less context-switching |
| Files changed/week | Breadth of work | Engineers touching more of the codebase? |
| PR merge rate | Delivery throughput | Reviews and merges happening faster? |
| First-time contributors | Onboarding velocity | New people contributing sooner? |
| Health score trend | Overall trajectory | Repo getting healthier over time? |
| Tool uses / test runs (hooks) | AI tool engagement | How much is Claude Code being used? |

### What to compare

1. **Baseline vs weekly trends** — the whole point of the baseline-then-delta design
2. **Week-over-week sparklines** (`/dsit-metrics-report`) — trajectory, not just snapshots
3. **Cumulative since baseline** — total impact over the measurement period

### Limitations

- **Correlation, not causation** — more commits could mean AI help or just a busy sprint
- **No quality signal** — doesn't measure bug rates, review quality, or test coverage
- **No time-to-resolution** — issue close times live in Jira/Linear, not git
- **LOC is noisy** — AI tools can inflate lines without proportional value

### Recommendation

The strongest story for leadership combines:
1. **This toolkit's CSV data** — hard numbers, week over week, no manual counting
2. **Qualitative survey** — "Did AI tools help this week? How?" (5 questions max)
3. **Ticket throughput** — from your project management tool

The unified 23-column CSV schema means you can pivot across developers, repos, and time periods in Excel. The cumulative-since-baseline numbers are your headline metric.

## Safety

- All git commands are **read-only** — no checkout, fetch, stash, reset, or write operations
- Warns if rebase, merge, or cherry-pick is in progress
- Only writes to `.claude/` directory — never modifies project source files
- Asks before touching `.gitignore`
- Safe to run on your active working copy

## Privacy

Everything stays in `.claude/metrics/` (gitignored). Never reads file contents, commit messages, or author names. Zero network calls. You decide when to share by manually emailing the CSV.

Optional hooks track tool usage timestamps only — disable with `export DSIT_METRICS_DISABLE_HOOKS=1`.

## CSV schema

Both baseline and weekly use the same 23-column header so they stack for export:

```
report_type,date,developer,commits,prs,lines_added,lines_removed,net_lines,
contributors,files,commits_small,commits_medium,commits_large,median_commit_size,
busiest_day,avg_hours_between,first_time_contributors,file_types,recent_tags,
conflict_ratio,branches,local_branches,total_tags
```

If activity hooks are installed (`/dsit-metrics-setup`), weekly CSVs append 3 extra columns: `tool_uses,test_runs,sessions`. The `/dsit-metrics-export` command handles mixed column counts automatically.
