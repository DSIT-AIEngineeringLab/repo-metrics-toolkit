# Research: Claude Code Metrics Toolkit

**Phase**: 0 — Outline & Research
**Date**: 2026-04-21 (v2 — simplified)

## Decision 1: Git Commands for Metric Extraction

**Decision**: Use standard git porcelain commands for all metric extraction.

**Commands selected**:
- Commits (non-merge): `git log --no-merges --oneline | wc -l`
- PRs (merge commits): `git log --merges --oneline | wc -l`
- Lines added/removed: `git log --numstat --format="" | awk`
- Contributors: `git log --format='%ae' | sort -u | wc -l`
- File count (baseline): `git ls-files | wc -l`
- Files changed (weekly): `git log --name-only --format="" | sort -u | wc -l`
- Time-windowed queries: `--since="7 days ago"` flag

**Alternatives rejected**: git shortlog (exposes author names), GitHub API (violates local-only), cloc (external dependency, reads file contents).

## Decision 2: Bash-Only — No jq

**Decision**: Use only bash built-ins and standard Unix utilities (awk, sed, grep, sort, wc, printf). No jq dependency.

**Rationale**: The user constraint is "git and bash only — no other tools." jq adds an install step that breaks the zero-dependency promise. Our data structures are simple enough for bash-native handling.

**How we replace jq**:
- JSON output: bash heredocs (`cat <<EOF`)
- JSON parsing: not needed — baseline stored as shell-sourceable .env file
- CSV output: `echo`/`printf` with comma separation
- Hook JSON parsing: `grep -o` / `sed` for extracting single fields from flat JSON

## Decision 3: Baseline Storage as .env

**Decision**: Store baseline as shell-sourceable key=value pairs (.env format) instead of JSON.

**Rationale**: A `.env` file can be loaded with `source .claude/metrics/baseline.env` — giving immediate access to all values as bash variables. No parsing library needed. Example:
```
BASELINE_TIMESTAMP="2026-04-21T10:00:00Z"
BASELINE_COMMITS=1245
BASELINE_PRS=234
```

**Alternatives rejected**: JSON (requires jq or fragile bash parsing), CSV (harder to source), SQLite (external dependency).

## Decision 4: Weekly Window Strategy

**Decision**: Rolling 7-day window with cumulative-since-baseline for gap coverage.

**Rationale**: Simple, no state tracking. Cumulative section shows total progress even if weeks are missed.

## Decision 5: Self-Bootstrapping Skills

**Decision**: Skills create their own scripts on first run. No separate setup script.

**Rationale**: Eliminates the setup.sh step entirely. The developer copies SKILL.md files (or runs /metrics-install) and everything just works on first invocation. Scripts are embedded as heredocs in the skill instructions.

## Decision 6: RTK-Style Distribution

**Decision**: The GitHub repo IS the distribution. Install via copying skill files to ~/.claude/skills/.

**Rationale**: Matches the RTK pattern — a repo of skills + hooks + scripts that get installed globally. No package manager needed. A /metrics-install skill handles the copy operation.

**Installation options**:
- Global: `~/.claude/skills/` (available in all projects)
- Per-project: `.claude/skills/` (single project only)
- The /metrics-install skill automates the global install

## Decision 7: Health Score Algorithm

**Decision**: Composite score (0-100) based on four weighted metrics from git history.

**Components**:
- Commit frequency (25%): commits per week averaged over last 4 weeks
- Contributor diversity (25%): ratio of weekly-active to total contributors
- Churn rate (25%): inverse of re-edit frequency (files changed 3+ times in 30 days)
- PR velocity (25%): merge commits per week over last 4 weeks

All derivable from git log without external tools or APIs.

## Decision 8: macOS Compatibility

**Decision**: POSIX-compatible date commands only. No GNU-specific flags.

**Specific mitigations**:
- Use `date -u +%Y-%m-%dT%H:%M:%SZ` for timestamps (works on both BSD and GNU)
- For `--since` in git: git handles its own date parsing
- For trend analysis: compare date strings lexicographically (YYYY-MM-DD sorts naturally)
