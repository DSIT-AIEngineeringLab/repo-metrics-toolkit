# Tasks: Claude Code Metrics Toolkit

**Input**: Design documents from `specs/001-metrics-toolkit/`
**Prerequisites**: plan.md, spec.md
**Dependencies**: git, bash only — no jq, no python, no node

**Organization**: Phased by priority. Core MVP first, then advanced skills, then polish.

## Phase 1: Core Scripts

**Purpose**: Bash scripts that do the actual git analysis. Everything else calls these.

- [x] T001 Implement scripts/analyze-repo.sh — accepts optional SINCE argument ("7 days ago"). When SINCE is empty: full-history mode using git log --no-merges for commits, git log --merges for PRs, git log --numstat with awk for lines added/removed, git log --format=%ae | sort -u for contributors, git ls-files for file count. When SINCE is set: same commands with --since="$SINCE", and git log --name-only for files changed. Output as shell-sourceable key=value pairs (COMMITS=N, PRS=N, etc). Handle empty repos (default all to 0). POSIX-compatible (Bash 3.2+). No jq. chmod +x.
- [x] T002 Implement scripts/compare-baseline.sh — sources .claude/metrics/baseline.env to load baseline values. Runs analyze-repo.sh with "7 days ago" for weekly data and without args for current totals. Computes cumulative deltas using bash arithmetic (CURRENT - BASELINE). Outputs key=value pairs for all three sections: WEEK_COMMITS, WEEK_PRS, etc; CUM_COMMITS, CUM_PRS, etc; plus BASELINE_TIMESTAMP. Exits with error if baseline.env missing. No jq. chmod +x.
- [x] T003 [P] Implement scripts/health-score.sh — computes repo health metrics using only git + bash: (1) commit frequency score (commits per week over last 4 weeks), (2) contributor diversity (unique contributors / total contributors ratio), (3) churn rate (lines changed in files modified more than 3 times in last 30 days), (4) PR velocity (merge commits per week over last 4 weeks). Outputs key=value pairs including HEALTH_SCORE (0-100 weighted composite). No jq. chmod +x.
- [x] T004 [P] Implement scripts/trend-analyzer.sh — reads all .claude/metrics/weekly-*.csv files, extracts weekly values, computes week-over-week deltas and direction (up/down/flat) for each metric. Outputs key=value pairs with TREND_COMMITS_DIRECTION=up, TREND_COMMITS_CHANGE=+5, etc. Generates ASCII sparkline strings for each metric using bash printf with block characters. No jq. chmod +x.

**Checkpoint**: All analysis scripts work standalone. Test: `bash scripts/analyze-repo.sh` in any git repo.

---

## Phase 2: Core Skills (MVP)

**Purpose**: The two essential skills that make the toolkit useful. Self-bootstrapping.

- [x] T005 Implement skills/dsit-metrics-baseline/SKILL.md — name: baseline, user-invocable: true, allowed-tools: Bash Read Write. Instructions: (1) check if .claude/metrics/bin/analyze-repo.sh exists; if not, create .claude/metrics/bin/ and .claude/metrics/ dirs, write analyze-repo.sh and compare-baseline.sh from embedded heredoc content, chmod +x, append .claude/metrics/ to .gitignore if not present. (2) Check for existing baseline.env — if found, display it and ask to confirm overwrite. (3) Run bash .claude/metrics/bin/analyze-repo.sh (no args = full history). (4) Save output to .claude/metrics/baseline.env. (5) Generate baseline.csv with header row (type,developer,timestamp,commits,prs_merged,lines_added,lines_removed,contributors,files) using echo/printf. (6) Copy weekly snapshot to .claude/metrics/history/ for trend tracking. (7) Display formatted results and next steps.
- [x] T006 Implement skills/dsit-metrics-weekly-update/SKILL.md — name: weekly-update, user-invocable: true, allowed-tools: Bash Read Write. Instructions: (1) check baseline.env exists, error if not. (2) Self-bootstrap scripts if missing (same as /baseline). (3) Run bash .claude/metrics/bin/compare-baseline.sh. (4) Display formatted report: This Week's Activity section and Cumulative Since Baseline section. (5) Save JSON to .claude/metrics/weekly-YYYY-MM-DD.json via heredoc. (6) Save CSV to .claude/metrics/weekly-YYYY-MM-DD.csv with header row (week_ending,developer,commits,prs,lines_added,lines_removed,net_lines,contributors,files_changed) using echo/printf. (7) Copy to history/ for trend tracking. (8) If hook data files exist (activity.jsonl, tests.jsonl, sessions.jsonl), count entries from last 7 days using grep on date prefix, include in report and append tool_uses,test_runs,sessions to CSV. (9) Display submission instructions.

**Checkpoint**: MVP complete. /baseline and /dsit-metrics-weekly-update work in any git repo. Test both in a fresh repo.

---

## Phase 3: Infrastructure Skills

**Purpose**: Installation and per-project setup

- [x] T007 Implement skills/dsit-metrics-install/SKILL.md — name: metrics-install, user-invocable: true, allowed-tools: Bash Read Write. Instructions: (1) detect the toolkit repo root (where this skill lives or was invoked from). (2) Copy all skill directories from skills/ to ~/.claude/skills/ (baseline/, weekly-update/, metrics-report/, metrics-health/, metrics-compare/, metrics-export/, metrics-setup/). Do NOT copy metrics-install itself to global (it's only needed once). (3) Copy scripts/ to a reference location or note that skills self-bootstrap scripts. (4) Print summary of installed skills and usage instructions. (5) Suggest running /dsit-metrics-setup in each project where hooks are wanted.
- [x] T008 Implement skills/dsit-metrics-setup/SKILL.md — name: metrics-setup, user-invocable: true, allowed-tools: Bash Read Write. Instructions: (1) Create .claude/hooks/ directory. (2) Write log-activity.sh, track-tests.sh, track-session.sh from embedded heredocs. (3) chmod +x all hooks. (4) Read existing .claude/settings.json if present, merge hook configuration (PostToolUse for activity+test hooks, SessionStart/SessionEnd for session hook), write updated settings.json. (5) Inject metrics context snippet into project CLAUDE.md if not already present — a brief section noting that metrics toolkit is installed, /baseline and /dsit-metrics-weekly-update are available, and .claude/metrics/ contains local metrics data. (6) Print summary of installed hooks and disable instructions (DSIT_METRICS_DISABLE_HOOKS=1).

**Checkpoint**: Global install works. Per-project hooks work. CLAUDE.md injection works.

---

## Phase 4: Advanced Skills

**Purpose**: Higher-value analytics beyond basic deltas

- [x] T009 Implement skills/dsit-metrics-report/SKILL.md — name: metrics-report, user-invocable: true, allowed-tools: Bash Read. Instructions: (1) self-bootstrap trend-analyzer.sh if missing. (2) Run compare-baseline.sh for current week data. (3) Run trend-analyzer.sh to get week-over-week trends and sparklines. (4) Generate a formatted markdown report with sections: Executive Summary (1-2 sentence overview), This Week (table of metrics with direction arrows), Trends (ASCII sparklines for commits, lines, contributors over available history), Cumulative Since Baseline (totals). (5) If hook data exists, add Claude Code Usage section. (6) Save to .claude/metrics/report-YYYY-MM-DD.md. (7) Display the full report.
- [x] T010 Implement skills/dsit-metrics-health/SKILL.md — name: metrics-health, user-invocable: true, allowed-tools: Bash Read. Instructions: (1) self-bootstrap health-score.sh if missing. (2) Run health-score.sh. (3) Display health scorecard: overall score (0-100), individual scores for commit frequency, contributor diversity, churn rate, PR velocity. Use text-based gauge visualization. (4) Provide actionable recommendations based on low scores (e.g., "Churn rate is high — consider breaking large changes into smaller PRs"). (5) Save to .claude/metrics/health-YYYY-MM-DD.json.
- [x] T011 Implement skills/dsit-metrics-compare/SKILL.md — name: metrics-compare, user-invocable: true, allowed-tools: Bash Read. Instructions: (1) accept arguments: two date ranges OR two branch names. (2) For date comparison: run analyze-repo.sh with --since for each period, display side-by-side. (3) For branch comparison: run analyze-repo.sh on each branch (git log branch1..branch2 pattern), display differences. (4) Highlight significant changes (>20% delta in any metric). (5) Display as formatted comparison table.
- [x] T012 Implement skills/dsit-metrics-export/SKILL.md — name: metrics-export, user-invocable: true, allowed-tools: Bash Read. Instructions: (1) scan .claude/metrics/ for all baseline.csv and weekly-*.csv files. (2) Concatenate into a single consolidated CSV with consistent columns, adding a source column. (3) Also generate a consolidated JSON with all historical data. (4) Save to .claude/metrics/export-YYYY-MM-DD.csv and .json. (5) Display file paths and row counts.

**Checkpoint**: All advanced skills work. Test /dsit-metrics-report, /dsit-metrics-health, /dsit-metrics-compare, /dsit-metrics-export.

---

## Phase 5: Hooks

**Purpose**: Optional background activity tracking

- [x] T013 [P] Implement hooks/log-activity.sh — reads JSON from stdin (PostToolUse event), checks DSIT_METRICS_DISABLE_HOOKS env var (exit 0 if "1"), extracts tool_name via grep/sed (no jq), filters for Bash|Edit|Write only, appends {"timestamp":"...","tool":"..."} to .claude/metrics/activity.jsonl using printf. set -euo pipefail. chmod +x.
- [x] T014 [P] Implement hooks/track-tests.sh — reads JSON from stdin, checks DSIT_METRICS_DISABLE_HOOKS (exit 0 if "1"), extracts command via grep/sed (no jq), matches npm test|pytest|go test|mvn test, appends {"timestamp":"...","command":"test"} to .claude/metrics/tests.jsonl. Never logs actual command. chmod +x.
- [x] T015 [P] Implement hooks/track-session.sh — reads JSON from stdin, checks DSIT_METRICS_DISABLE_HOOKS (exit 0 if "1"), extracts hook_event_name via grep/sed, appends {"timestamp":"...","event":"start"} or {"timestamp":"...","event":"end"} to .claude/metrics/sessions.jsonl. chmod +x.

**Checkpoint**: Hooks work silently in background. Test by checking .jsonl files after Claude Code usage.

---

## Phase 6: Polish

**Purpose**: Edge cases, compatibility, documentation

- [x] T016 [P] Validate all scripts handle empty repos (0 commits) — all metrics default to 0, no errors
- [x] T017 [P] Validate POSIX date compatibility — no GNU-specific date flags, works on macOS BSD + Linux GNU
- [x] T018 [P] Validate scripts handle binary files in git log --numstat (binary shows "-" instead of numbers)
- [x] T019 Write README.md at repo root — install instructions (global via /dsit-metrics-install or manual copy), usage guide for each skill, hook setup, CSV format documentation, privacy statement
- [x] T020 End-to-end validation — in a fresh git repo: install globally, run /baseline, make commits, run /dsit-metrics-weekly-update, run /dsit-metrics-report, run /dsit-metrics-health, verify all outputs

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1 (Scripts)**: No dependencies — start immediately
- **Phase 2 (Core Skills)**: Depends on T001, T002 (core scripts)
- **Phase 3 (Infrastructure)**: Depends on Phase 2 (skills must exist to install)
- **Phase 4 (Advanced)**: Depends on T001, T002 (core scripts), T003, T004 (advanced scripts)
- **Phase 5 (Hooks)**: No dependencies (standalone scripts)
- **Phase 6 (Polish)**: Depends on all prior phases

### Parallel Opportunities

- T001 + T002 can run in parallel (different files)
- T003 + T004 can run in parallel (different files, both in Phase 1)
- T005 + T006 can run in parallel after T001/T002 complete
- T009-T012 (all advanced skills) can run in parallel after Phase 1
- T013 + T014 + T015 (all hooks) can run in parallel
- T016 + T017 + T018 (all validation) can run in parallel

### MVP Path (fastest to value)

1. T001, T002 (parallel) → core scripts
2. T005, T006 (parallel) → /baseline + /dsit-metrics-weekly-update
3. **STOP: MVP usable** — copy two skill files, /baseline works

### Full Toolkit Path

1. T001-T004 (scripts, parallel where marked)
2. T005-T006 (core skills)
3. T007-T008 (infrastructure)
4. T009-T012 (advanced skills, parallel)
5. T013-T015 (hooks, parallel)
6. T016-T020 (polish)

---

## Notes

- Every skill self-bootstraps its required scripts on first run
- Scripts are also available standalone for testing outside Claude Code
- No jq anywhere — all JSON output via heredoc/printf, all parsing via grep/sed/awk/source
- Hook JSON parsing uses grep/sed instead of jq (simple flat structures only)
- The repo structure mirrors the install target: skills/ → ~/.claude/skills/
