# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A distributable metrics toolkit for Claude Code. Users install skills globally via `bash install.sh` (or `/dsit-metrics-install`), then run `/dsit-metrics-baseline` and `/dsit-metrics-weekly-update` in any git repo. Only requires git + bash. Zero network calls, zero external dependencies. All git commands are read-only.

## Architecture

Three layers:

- **`skills/`** — 9 SKILL.md files invoked as `/dsit-metrics-*` commands. Self-bootstrap scripts on first run.
- **`scripts/`** — 4 bash scripts doing git analysis. Output key=value pairs (shell-sourceable).
- **`hooks/`** — 3 optional bash hooks for background activity tracking.

### Key design decisions

- **Fast baseline**: uses `git rev-list --count` (instant) not full numstat scan. Heavy analysis only runs in weekly windowed mode.
- **No jq**: all JSON via heredoc/printf, baseline stored as `.env` (shell-sourceable), CSV via echo. No JSON parsing anywhere.
- **Safe by design**: every git command is read-only. Scripts detect rebase/merge/cherry-pick in progress and warn. Only writes to `.claude/` directory.
- **Unified CSV schema**: baseline and weekly share identical 23-column headers so they stack for `/dsit-metrics-export`.

### Data flow

```
/dsit-metrics-baseline       → analyze-repo.sh (no args, fast)  → baseline.env + baseline.csv
/dsit-metrics-weekly-update  → compare-baseline.sh (7 day window) → weekly-YYYY-MM-DD.csv + .json
/dsit-metrics-report         → trend-analyzer.sh (reads history/) → report-YYYY-MM-DD.md
/dsit-metrics-health         → health-score.sh (4-week windows)  → health-YYYY-MM-DD.json
```

### Script inter-dependencies

`compare-baseline.sh` calls `analyze-repo.sh` twice (weekly + current totals) and parses baseline.env. It uses temp files + `while IFS='=' read` for safe parsing (no eval, no source of untrusted data).

### Bootstrap paths

Skills self-bootstrap scripts to `.claude/metrics/bin/` and data to `.claude/metrics/` on first run.

## Constitution

Defined in `.specify/memory/constitution.md`. Non-negotiable rules: only git log metadata, zero network calls, git + bash only, all hooks opt-in, only `.claude/` directory.

## Testing

```bash
shellcheck scripts/*.sh hooks/*.sh       # lint (must pass clean)
bash scripts/analyze-repo.sh             # baseline mode (22 key=value fields)
bash scripts/analyze-repo.sh "7 days ago" # windowed mode
bash scripts/health-score.sh             # health score 0-100
```

Edge cases: empty repo (all zeros), binary files (skipped in numstat), repos with 100k+ commits (fast baseline).

## Spec artifacts

Design docs in `specs/001-metrics-toolkit/`: spec.md, plan.md, tasks.md, data-model.md, research.md, contracts/, quickstart.md.

<!-- SPECKIT START -->
For additional context about technologies to be used, project structure,
shell commands, and other important information, read the current plan
at specs/001-metrics-toolkit/plan.md
<!-- SPECKIT END -->
