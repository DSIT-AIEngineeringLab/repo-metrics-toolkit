# Implementation Plan: Claude Code Metrics Toolkit

**Branch**: `001-metrics-toolkit` | **Date**: 2026-04-21 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `specs/001-metrics-toolkit/spec.md`

## Summary

A GitHub repo that IS the distribution for a local-only, privacy-safe metrics toolkit. Users tell Claude to install it from the repo URL. Claude copies skills to ~/.claude/skills/ (global), hooks to project .claude/hooks/, and a CLAUDE.md snippet so Claude is always aware of the metrics context. Skills self-bootstrap on first run in any git repo — creating .claude/metrics/bin/ and .claude/metrics/ locally. Only requires git and bash.

## Technical Context

**Language/Version**: Bash (POSIX-compatible, targeting Bash 3.2+ for macOS)
**Primary Dependencies**: git (required) — nothing else
**Storage**: Local filesystem — .env, CSV, JSON, JSONL files in .claude/metrics/
**Testing**: Manual validation against test repos
**Target Platform**: macOS, Linux, WSL
**Project Type**: Distributable skill toolkit (RTK-style repo-as-distribution)
**Constraints**: Offline-capable, zero network calls, bash + git only, no jq/python/node

## Constitution Check

| Principle | Status | Evidence |
|-----------|--------|----------|
| I. Privacy-First | PASS | Only git log metadata. No file contents, commit messages, or author names. |
| II. Local-Only | PASS | Zero network calls. All output to .claude/metrics/. |
| III. Non-Invasive | PASS | All files in .claude/. Only .gitignore touched (additive). |
| IV. Developer-Controlled | PASS | On-demand skills. Hooks are opt-in. Manual CSV submission. |
| V. Simplicity | PASS | Bash + git only. No compiled binaries, no jq, no build steps. |
| VI. Portability | PASS | Copy-to-install. Air-gapped. macOS/Linux/WSL. |
| VII. Transparency | PASS | All scripts are plain-text bash. Skills are markdown. |

## Distribution Model (RTK-style)

This repo IS the toolkit distribution. Install flow:

```
User: "install metrics toolkit from github.com/org/claude-metrics-toolkit"
Claude: clones repo, copies skills to ~/.claude/skills/, done.

User (in any repo): /baseline
Skill: self-bootstraps .claude/metrics/bin/ and .claude/metrics/, runs analysis
```

## Project Structure

### What the repo ships (distribution)

```text
skills/
├── metrics-install/SKILL.md    # /dsit-metrics-install — global installer
├── baseline/SKILL.md           # /baseline — establish baseline
├── weekly-update/SKILL.md      # /dsit-metrics-weekly-update — weekly delta report
├── metrics-report/SKILL.md     # /dsit-metrics-report — formatted markdown summary
├── metrics-health/SKILL.md     # /dsit-metrics-health — repo health score
├── metrics-compare/SKILL.md    # /dsit-metrics-compare — compare periods/branches
├── metrics-export/SKILL.md     # /dsit-metrics-export — consolidated export
└── metrics-setup/SKILL.md      # /dsit-metrics-setup — install hooks in current project
scripts/
├── analyze-repo.sh             # core: git history analyzer (bash-only)
├── compare-baseline.sh         # core: delta calculator (bash-only)
├── health-score.sh             # advanced: repo health metrics
└── trend-analyzer.sh           # advanced: week-over-week trends
hooks/
├── log-activity.sh             # PostToolUse: tool usage logger
├── track-tests.sh              # PostToolUse: test run tracker
└── track-session.sh            # Session: start/end tracker
README.md                       # install instructions
```

### What gets created per-project (on first /baseline run)

```text
.claude/
├── metrics/                    # output directory (gitignored)
│   ├── baseline.env            # baseline snapshot (shell-sourceable)
│   ├── baseline.csv            # baseline CSV
│   ├── weekly-YYYY-MM-DD.csv   # weekly report CSV
│   ├── weekly-YYYY-MM-DD.json  # weekly report JSON
│   ├── history/                # weekly snapshots for trend analysis
│   ├── activity.jsonl          # optional: tool usage log
│   ├── tests.jsonl             # optional: test run log
│   └── sessions.jsonl          # optional: session log
├── scripts/
│   ├── analyze-repo.sh         # copied/bootstrapped from toolkit
│   ├── compare-baseline.sh     # copied/bootstrapped from toolkit
│   ├── health-score.sh         # copied on first /dsit-metrics-health
│   └── trend-analyzer.sh       # copied on first /dsit-metrics-report
└── hooks/                      # optional, via /dsit-metrics-setup
    ├── log-activity.sh
    ├── track-tests.sh
    └── track-session.sh
```

## Skills Overview

### Core (MVP)
| Skill | Purpose |
|-------|---------|
| /dsit-metrics-install | Global installer — copies all skills to ~/.claude/skills/ |
| /baseline | Establish baseline metrics for current repo (self-bootstraps) |
| /dsit-metrics-weekly-update | Generate weekly delta report with CSV output |

### Advanced
| Skill | Purpose |
|-------|---------|
| /dsit-metrics-report | Formatted markdown summary with trends, week-over-week comparisons |
| /dsit-metrics-health | Repo health score — commit frequency, contributor diversity, churn rate |
| /dsit-metrics-compare | Compare two time periods or two branches |
| /dsit-metrics-export | Export all historical metrics as consolidated CSV/JSON |

### Infrastructure
| Skill | Purpose |
|-------|---------|
| /dsit-metrics-setup | Install optional hooks in current project + inject CLAUDE.md snippet |

## Complexity Tracking

No violations. Design is minimal per constitution Principle V.
