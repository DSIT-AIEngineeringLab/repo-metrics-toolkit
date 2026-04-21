# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A distributable metrics toolkit for Claude Code. Users install skills globally, then run `/baseline` and `/weekly-update` in any git repo to track activity. Only requires git + bash. Zero network calls, zero external dependencies.

## Architecture

Three layers, each in its own directory:

- **`skills/`** — 8 SKILL.md files that users invoke as `/commands`. These are the interface. They self-bootstrap scripts on first run.
- **`scripts/`** — 4 bash scripts that do the actual git analysis. Skills embed these as heredocs and write them to `.claude/scripts/` in the target project on first invocation.
- **`hooks/`** — 3 optional bash hooks for background activity tracking. Installed per-project via `/metrics-setup`.

### Data flow

```
/baseline → analyze-repo.sh → baseline.env + baseline.csv
/weekly-update → compare-baseline.sh → weekly-YYYY-MM-DD.csv + .json
/metrics-report → trend-analyzer.sh → report-YYYY-MM-DD.md (sparklines)
/metrics-health → health-score.sh → health-YYYY-MM-DD.json (0-100 score)
```

### Self-bootstrap pattern

When `/baseline` runs in a new repo, it checks for `.claude/scripts/analyze-repo.sh`. If missing, it creates `.claude/scripts/` and `.claude/metrics/`, writes all core scripts from heredocs embedded in the SKILL.md, and adds `.claude/metrics/` to `.gitignore`. Other skills follow the same pattern for their dependencies.

### Storage format

Baseline is stored as a shell-sourceable `.env` file (not JSON) so scripts can `source` it directly without jq. CSV output uses `echo`/`printf`. Weekly JSON is generated via heredoc. No JSON parsing anywhere.

## Constitution (non-negotiable)

Defined in `.specify/memory/constitution.md`. Key rules:

1. **Only git log metadata** — never file contents, commit messages, author names, or file paths
2. **Zero network calls** — everything local
3. **Only .claude/ directory** — never modify existing project files (except additive .gitignore append)
4. **Git + bash only** — no jq, no python, no node, no compiled binaries
5. **All hooks opt-in** with `DISABLE_ACTIVITY_LOG=1` kill switch

## Testing

No automated test suite. Validate manually:

```bash
bash scripts/analyze-repo.sh                    # full history, outputs key=value
bash scripts/analyze-repo.sh "7 days ago"       # windowed mode
bash scripts/health-score.sh                    # health score 0-100
```

Test edge case: empty repo (should output all zeros, no errors).

## Spec artifacts

Design docs live in `specs/001-metrics-toolkit/`: spec.md, plan.md, tasks.md, data-model.md, research.md, contracts/, quickstart.md. The plan.md has the full project structure and skills overview.

<!-- SPECKIT START -->
For additional context about technologies to be used, project structure,
shell commands, and other important information, read the current plan
at specs/001-metrics-toolkit/plan.md
<!-- SPECKIT END -->
