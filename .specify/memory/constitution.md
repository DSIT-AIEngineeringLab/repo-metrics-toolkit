<!--
Sync Impact Report
==================
Version change: 0.0.0 → 1.0.0 (initial ratification)
Modified principles: N/A (all new)
Added sections:
  - 7 Core Principles (Privacy-First, Local-Only, Non-Invasive,
    Developer-Controlled, Simplicity, Portability, Transparency)
  - Data Boundaries (additional constraints)
  - Development Workflow
  - Governance
Removed sections: None
Templates requiring updates:
  - .specify/templates/plan-template.md — ✅ no changes needed
    (Constitution Check section will be filled dynamically)
  - .specify/templates/spec-template.md — ✅ no changes needed
  - .specify/templates/tasks-template.md — ✅ no changes needed
Follow-up TODOs: None
-->

# Claude Code Metrics Toolkit Constitution

## Core Principles

### I. Privacy-First

All data collection MUST be limited to git log metadata only.
The toolkit MUST NEVER access:

- Source code or file contents
- Commit messages or descriptions
- Individual author names (only aggregate counts)
- File paths or directory names
- Uncommitted or staged changes
- Environment variables beyond $USER (local Unix username, stored in CSVs as the `developer` column)

**Rationale**: Developers trust the toolkit because it cannot
exfiltrate intellectual property. This is a hard constraint
that cannot be relaxed for convenience.

### II. Local-Only

The toolkit MUST make zero network calls during any operation.
All data MUST remain on the developer's local filesystem until
the developer explicitly chooses to share it.

- No telemetry, analytics, or phone-home behavior
- No automatic uploads or sync
- No dependency on remote services for any feature
- All operations MUST succeed without internet connectivity

**Rationale**: Government and enterprise environments require
air-gap compatibility. Even in connected environments, local-only
ensures compliance with data sovereignty policies.

### III. Non-Invasive

The toolkit MUST install exclusively within the `.claude/`
directory. It MUST NOT:

- Modify existing project files (source, config, CI/CD)
- Add dependencies to the project's package manager
- Alter the project's build or test pipeline
- Require changes to the project's directory structure

The only exception is appending `.claude/metrics/` to
`.gitignore` during setup (additive, non-destructive).

**Rationale**: Adoption requires zero risk to existing
workflows. A developer MUST be able to remove the toolkit
by deleting `.claude/` with no side effects.

### IV. Developer-Controlled

Developers MUST have explicit control over every data
disclosure event. Specifically:

- Baseline and weekly reports are generated on-demand only
- CSV files MUST be manually submitted (email or upload)
- Optional hooks MUST be opt-in with a global disable switch
- No scheduled or background data collection without consent

**Rationale**: Developer autonomy is non-negotiable.
The toolkit serves the developer; the developer does not
serve the toolkit.

### V. Simplicity

The toolkit MUST have exactly two dependencies:

- Required: `git` and `bash` — nothing else
- Implementation: Bash scripts + Claude Code skills/hooks
- No jq, no python, no node, no compiled binaries
- No package managers, installers, or build steps

Every script MUST be readable by a junior developer in
under 5 minutes. Prefer verbose clarity over clever brevity.

**Rationale**: Simplicity enables auditability, portability,
and maintainability. Complex tooling creates resistance to
adoption and barriers to contribution.

### VI. Portability

The toolkit MUST work in any environment where `git` and
`bash` are available:

- Air-gapped networks (copy-to-install via USB/archive)
- macOS, Linux, and WSL environments
- Any git repository regardless of size or hosting provider
- No cloud accounts, API keys, or service credentials required

Installation MUST complete in under 1 minute by copying
skill files to ~/.claude/skills/ (global) or .claude/skills/
(per-project). RTK-style repo-as-distribution.

**Rationale**: The toolkit targets diverse government
departments with varying infrastructure constraints.
Portability maximizes reach.

### VII. Transparency

Every script, skill definition, and hook MUST be
human-readable and inspectable. Developers MUST be able to:

- Read the source of every script before running it
- Verify exactly what data is collected by examining code
- Understand the full data flow from collection to CSV output
- Audit hook behavior by reviewing `.claude/settings.json`

No obfuscation, minification, or binary-only distribution.

**Rationale**: Trust requires verifiability. Transparency
is not optional — it is the mechanism by which all other
principles are enforced.

## Data Boundaries

The toolkit collects and reports ONLY the following metrics:

| Metric | Baseline | Weekly | Source |
|--------|----------|--------|--------|
| Commit count (non-merge) | Total | Delta | `git log --no-merges` |
| PR count (merge commits) | Total | Delta | `git log --merges` |
| Lines added | Total | Delta | `git log --numstat` |
| Lines removed | Total | Delta | `git log --numstat` |
| Contributor count | Total | Active | `git log --format=%ae` |
| File count / changed | Total | Changed | `git ls-files` / `git log --name-only` |

Optional hook data (opt-in only):

| Metric | Source | What is logged |
|--------|--------|----------------|
| Tool usage | PostToolUse hook | Timestamp + tool name only |
| Test runs | PostToolUse hook | Timestamp + "test" label only |
| Sessions | Session hooks | Timestamp + start/end label only |

Additionally, the `$USER` environment variable (local Unix username)
is stored in CSV output as the `developer` column. This is the only
personally-identifying value persisted to output files. Git author
emails are used for counting unique contributors but are never
written to baseline.env, CSV, or JSON output.

Anything not in these tables MUST NOT be collected.

## Development Workflow

### For Toolkit Development

1. All changes MUST maintain backward compatibility with
   existing baseline.json files
2. New metrics MUST be additive — never remove or rename
   existing CSV columns
3. Scripts MUST be tested against repos with: zero commits,
   one commit, thousands of commits, and binary files
4. Hook changes MUST preserve the opt-in/disable pattern
5. CSV output MUST conform to RFC 4180

### For Toolkit Users

1. Install skills globally: copy to `~/.claude/skills/` or run `/dsit-metrics-install`
2. Run `/baseline` once per repo (self-bootstraps everything)
3. Run `/dsit-metrics-weekly-update` weekly (or as needed)
4. Manually submit CSV files through approved channels
5. Optionally run `/dsit-metrics-setup` to install activity hooks
6. Use `/dsit-metrics-report`, `/dsit-metrics-health`, `/dsit-metrics-compare`, `/dsit-metrics-export` for deeper analysis

## Governance

This constitution defines the non-negotiable principles for
the Claude Code Metrics Toolkit. All contributions, extensions,
and modifications MUST comply.

- **Amendment process**: Propose changes via pull request with
  rationale. Principles I (Privacy-First) and II (Local-Only)
  require unanimous approval. Other principles require standard
  review.
- **Versioning**: Constitution follows semantic versioning.
  MAJOR = principle removal or redefinition. MINOR = new
  principle or material expansion. PATCH = clarification or
  wording fix.
- **Compliance**: Every PR MUST be reviewed against this
  constitution. Violations block merge.
- **Guidance**: Use `CLAUDE.md` for runtime development
  guidance that supplements but does not override this
  constitution.

**Version**: 1.1.0 | **Ratified**: 2026-04-21 | **Last Amended**: 2026-04-21
