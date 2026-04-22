# Feature Specification: Claude Code Metrics Toolkit

**Feature Branch**: `001-metrics-toolkit`
**Created**: 2026-04-21
**Status**: Draft (v2 — simplified)
**Input**: Local-only, privacy-safe metrics toolkit for GitHub repos with baseline + weekly update workflow

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Install and Establish Baseline (Priority: P1)

A developer wants to start tracking metrics for their repository. They copy the toolkit's skill files into their global Claude Code skills directory (or project-level). Then they run `/baseline` in any git repo. On first run, the skill self-bootstraps — creating the necessary scripts and directories automatically. Within seconds they have a baseline snapshot saved locally.

**Why this priority**: Without installation and baseline, no other features work. This is the foundation.

**Independent Test**: Copy skill files to ~/.claude/skills/, open any git repo in Claude Code, run /baseline. Verify baseline.env and baseline.csv are created with accurate metrics.

**Acceptance Scenarios**:

1. **Given** a developer has copied the skill files to ~/.claude/skills/, **When** they run `/baseline` in any git repository, **Then** the skill creates .claude/metrics/bin/ and .claude/metrics/ directories, writes the analysis scripts, adds .claude/metrics/ to .gitignore, and runs the analysis
2. **Given** the skill has self-bootstrapped, **When** `/baseline` completes, **Then** a baseline.env file is saved containing total commits, PRs merged, lines added/removed, contributor count, and file count
3. **Given** the skill has run, **When** `/baseline` completes, **Then** a baseline.csv file is saved in RFC 4180 format with a header row
4. **Given** a baseline already exists, **When** the developer runs `/baseline` again, **Then** they are warned and asked whether to overwrite
5. **Given** the developer is NOT in a git repository, **When** they run `/baseline`, **Then** they receive a clear error message

---

### User Story 2 - Weekly Update Report Generation (Priority: P1)

A developer wants to see what changed in their repo this week. They run `/dsit-metrics-weekly-update` and get a formatted report showing this week's commits, PRs, lines changed, active contributors, and files touched. They also see cumulative totals since baseline. A CSV file is saved locally, ready to email.

**Why this priority**: This is the core recurring value — the weekly cadence that makes the toolkit useful beyond a one-time snapshot.

**Independent Test**: Establish a baseline, make some commits, run `/dsit-metrics-weekly-update`. Verify the CSV contains accurate delta values.

**Acceptance Scenarios**:

1. **Given** a baseline exists, **When** the developer runs `/dsit-metrics-weekly-update`, **Then** they see a formatted report showing this week's activity (commits, PRs, lines added, lines removed, net lines, active contributors, files changed)
2. **Given** a baseline exists, **When** the developer runs `/dsit-metrics-weekly-update`, **Then** they also see cumulative changes since baseline (total new commits, total new PRs, net line change)
3. **Given** a baseline exists, **When** the developer runs `/dsit-metrics-weekly-update`, **Then** a weekly-YYYY-MM-DD.csv and weekly-YYYY-MM-DD.json file are saved to .claude/metrics/
4. **Given** NO baseline exists, **When** the developer runs `/dsit-metrics-weekly-update`, **Then** they receive a clear error telling them to run `/baseline` first
5. **Given** the developer missed a week, **When** they run `/dsit-metrics-weekly-update`, **Then** the weekly section shows the last 7 days of activity only, while the cumulative section shows all changes since baseline regardless of gaps

---

### User Story 3 - CSV Submission Workflow (Priority: P2)

After generating a weekly update, a developer reviews the CSV and emails it to their metrics team. The toolkit provides clear file paths and submission instructions. No automatic uploads ever occur.

**Why this priority**: Submission is essential for the organizational use case but secondary to data generation.

**Independent Test**: Generate a weekly update, verify the CSV exists, is well-formed, and opens correctly in a spreadsheet application.

**Acceptance Scenarios**:

1. **Given** a weekly update has been generated, **When** the developer looks at the output, **Then** they see the exact file path to the CSV and clear submission instructions
2. **Given** a weekly CSV exists, **When** it is opened in any spreadsheet application, **Then** it is correctly formatted with headers and properly escaped values
3. **Given** the toolkit is running, **When** any operation completes, **Then** zero network calls have been made

---

### User Story 4 - Optional Activity Hook Tracking (Priority: P3)

A developer wants more granular tracking of their Claude Code usage. They run `/dsit-metrics-setup` to install optional hooks that track tool usage, test runs, and sessions. This data enriches weekly reports.

**Why this priority**: Enhancement for teams wanting deeper insight. Core toolkit works without hooks.

**Independent Test**: Run /dsit-metrics-setup, perform Claude Code actions, run /dsit-metrics-weekly-update. Verify enhanced CSV includes tool_uses, test_runs, sessions columns.

**Acceptance Scenarios**:

1. **Given** the developer runs `/dsit-metrics-setup`, **Then** hook scripts are written to .claude/hooks/ and .claude/settings.json is configured
2. **Given** hooks are installed, **When** the developer uses Claude Code tools, **Then** timestamps and tool names are logged to .claude/metrics/activity.jsonl
3. **Given** hooks are installed and activity data exists, **When** `/dsit-metrics-weekly-update` runs, **Then** the report includes tool usage, test run, and session counts
4. **Given** hooks are installed, **When** the developer sets DSIT_METRICS_DISABLE_HOOKS=1, **Then** all hook logging is suppressed

---

### User Story 5 - Global Installation from Repository (Priority: P2)

A developer wants to install the metrics toolkit so it's available in every project. They point Claude at the toolkit repository and ask it to install the skills globally. From then on, /baseline and /dsit-metrics-weekly-update work in any git repo.

**Why this priority**: Global installation is the primary distribution mechanism.

**Independent Test**: Clone the toolkit repo, copy skills to ~/.claude/skills/, open a different git repo, verify /baseline and /dsit-metrics-weekly-update are available.

**Acceptance Scenarios**:

1. **Given** the toolkit repo is cloned, **When** the developer asks Claude to install it globally, **Then** skill files are copied to ~/.claude/skills/ and are immediately available
2. **Given** skills are globally installed, **When** the developer opens any git repo and runs /baseline, **Then** the skill self-bootstraps scripts and metrics directories in that project

---

### User Story 6 - Formatted Metrics Report with Trends (Priority: P2)

A developer wants a richer view of their repo activity than raw CSVs. They run `/dsit-metrics-report` and get a formatted markdown summary with an executive overview, week-over-week comparisons, and ASCII sparklines showing metric trends over time.

**Why this priority**: Transforms raw data into actionable insight — makes the toolkit genuinely useful day-to-day.

**Independent Test**: Run /baseline, generate several weekly updates, then run /dsit-metrics-report. Verify markdown output includes trend sparklines and direction indicators.

**Acceptance Scenarios**:

1. **Given** a baseline and at least one weekly update exist, **When** the developer runs `/dsit-metrics-report`, **Then** they see a formatted markdown report with This Week, Trends, and Cumulative sections
2. **Given** multiple weekly snapshots exist in history/, **When** `/dsit-metrics-report` runs, **Then** ASCII sparklines show metric trends over available history

---

### User Story 7 - Repo Health Score (Priority: P3)

A developer wants a quick health check on their repo. They run `/dsit-metrics-health` and get a composite score (0-100) based on commit frequency, contributor diversity, code churn, and PR velocity — with actionable recommendations for low scores.

**Why this priority**: Unique insight not available from basic metrics.

**Independent Test**: Run /dsit-metrics-health on repos with varying activity levels. Verify scores scale appropriately and recommendations are relevant.

**Acceptance Scenarios**:

1. **Given** a git repo with history, **When** the developer runs `/dsit-metrics-health`, **Then** they see an overall health score (0-100) and individual component scores
2. **Given** a low score in any component, **When** the report displays, **Then** it includes an actionable recommendation for improvement

---

### User Story 8 - Compare Periods or Branches (Priority: P3)

A developer wants to compare activity between two time periods or two branches. They run `/dsit-metrics-compare` with arguments and get a side-by-side comparison highlighting significant differences.

**Why this priority**: Useful for sprint retrospectives and branch analysis.

**Acceptance Scenarios**:

1. **Given** the developer provides two date ranges, **When** they run `/dsit-metrics-compare`, **Then** they see a side-by-side table of metrics for each period
2. **Given** significant differences (>20% delta), **When** the comparison displays, **Then** those metrics are highlighted

---

### Edge Cases

- What happens when a repository has zero commits? The baseline should report all zeros and succeed.
- What happens when git history is rewritten (force push)? Metrics may show negative values — this is expected.
- What happens when the repo is a monorepo? The toolkit analyzes the entire repo as one unit.
- What happens on an air-gapped machine? The toolkit works fully offline — only reads local git history.
- What happens when .claude/metrics/ is deleted? The baseline is lost; re-run /baseline.
- What happens when scripts are missing but baseline.env exists? /dsit-metrics-weekly-update should detect missing scripts and re-bootstrap them.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: On first invocation, /baseline skill MUST self-bootstrap by creating .claude/metrics/bin/, .claude/metrics/ directories, writing analysis scripts, and adding .claude/metrics/ to .gitignore
- **FR-002**: System MUST analyze git commit history to extract: total commits (non-merge), merged PRs (merge commits), lines added, lines removed, unique contributor count, and file count
- **FR-003**: System MUST support two analysis modes: full-history (baseline) and time-windowed (last 7 days for weekly updates)
- **FR-004**: System MUST save baseline metrics as both shell-sourceable .env format (.claude/metrics/baseline.env) and CSV (.claude/metrics/baseline.csv)
- **FR-005**: System MUST calculate weekly deltas showing this week's activity AND cumulative changes since baseline
- **FR-006**: System MUST save weekly reports as both CSV (.claude/metrics/weekly-YYYY-MM-DD.csv) and JSON (.claude/metrics/weekly-YYYY-MM-DD.json) with date-stamped filenames
- **FR-007**: System MUST warn before overwriting an existing baseline and require explicit confirmation
- **FR-008**: System MUST fail with a clear error if /dsit-metrics-weekly-update is run without an existing baseline
- **FR-009**: System MUST add .claude/metrics/ to .gitignore on first bootstrap
- **FR-010**: System MUST never make any network calls — all operations are local-only
- **FR-011**: System MUST only read git log metadata — never store or output file contents, commit messages, individual author names, or uncommitted changes
- **FR-012**: System MUST include developer identifier (USER env var) in all CSV outputs
- **FR-013**: System MUST provide optional activity hooks (tool usage, test runs, session tracking) installable via /dsit-metrics-setup skill
- **FR-014**: System MUST support a disable mechanism (DSIT_METRICS_DISABLE_HOOKS=1) for ALL optional hooks
- **FR-015**: System MUST operate using only git and bash — no other runtime dependencies
- **FR-016**: System MUST produce CSV files that conform to RFC 4180
- **FR-017**: System MUST work in air-gapped environments
- **FR-018**: System MUST be distributable as a set of SKILL.md files that can be installed globally (~/.claude/skills/) or per-project (.claude/skills/)
- **FR-019**: /dsit-metrics-report MUST generate a formatted markdown summary with week-over-week trend comparisons and ASCII sparklines for each metric
- **FR-020**: /dsit-metrics-health MUST compute a repo health score (0-100) based on commit frequency, contributor diversity, churn rate, and PR velocity — all derived from git log only
- **FR-021**: /dsit-metrics-compare MUST support comparing two time periods or two branches, showing side-by-side metric differences
- **FR-022**: /dsit-metrics-export MUST consolidate all historical baseline and weekly CSVs into a single export file
- **FR-023**: /dsit-metrics-install MUST copy all toolkit skills to ~/.claude/skills/ for global availability
- **FR-024**: /dsit-metrics-setup MUST inject a CLAUDE.md snippet so Claude is aware of the metrics context in the project

### Key Entities

- **Baseline**: A snapshot of the repository's entire git history. Contains timestamp, commits, PRs, lines added/removed, contributor count, file count. Stored as shell-sourceable .env file.
- **Weekly Update**: A delta report comparing the last 7 days against baseline. Contains weekly activity and cumulative changes since baseline.
- **Activity Log**: Optional append-only log of Claude Code tool usage events (timestamps and tool names only). Stored as JSONL.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A developer can install the toolkit (copy skill files) and establish a baseline in under 1 minute
- **SC-002**: Weekly update generation completes in under 10 seconds for repositories with up to 100,000 commits
- **SC-003**: Generated CSV files open correctly in spreadsheet applications with no manual formatting
- **SC-004**: 100% of toolkit operations work without internet connectivity
- **SC-005**: Zero source code, file contents, or commit message text appears in any generated output
- **SC-006**: A non-technical team lead can understand the weekly report format from column headers alone
- **SC-007**: The toolkit can be installed by copying SKILL.md files — no package managers, build steps, or external scripts
- **SC-008**: The toolkit requires only git and bash — no other tools or languages

## Assumptions

- Developers have git installed and are working within a git repository
- Developers have Claude Code installed and can invoke skills via slash commands
- The USER environment variable is available (standard on Unix-like systems)
- Weekly reports cover a rolling 7-day window from execution time, not calendar weeks
- The .claude/ directory is an acceptable location for toolkit files
- Merge commits are used as a proxy for merged PRs — this is an approximation
- Skills can be installed globally to ~/.claude/skills/ for cross-project use
