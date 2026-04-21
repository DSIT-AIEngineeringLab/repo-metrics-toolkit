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
/baseline              # once per repo — snapshots git history
/weekly-update         # weekly — generates CSV delta report
```

### Advanced

```
/metrics-report        # markdown summary with trend sparklines
/metrics-health        # repo health score (0-100)
/metrics-compare       # compare two time periods or branches
/metrics-export        # consolidate all history into one file
/metrics-setup         # install optional activity tracking hooks
```

## What it measures

Commits, merged PRs, lines added/removed, contributors, files changed — all from `git log`. Never reads file contents, commit messages, or author names. Never makes network calls.

## Privacy

Everything stays in `.claude/metrics/` (gitignored). You decide when to share by manually emailing the CSV. Optional hooks track tool usage timestamps only — disable with `export DISABLE_ACTIVITY_LOG=1`.
