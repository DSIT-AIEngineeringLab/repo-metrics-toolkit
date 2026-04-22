---
name: dsit-metrics-health
description: Generate a repo health score (0-100) based on commit frequency, contributor diversity, churn rate, and PR velocity.
when_to_use: When a developer wants a quick health check on their repository with actionable recommendations.
user-invocable: true
allowed-tools: Bash Read Write
---

# Repo Health Score

Compute a composite health score for the repository based on four metrics derived entirely from git history. No external tools or APIs needed.

## Instructions

1. **Self-bootstrap if needed**: If `.claude/metrics/bin/analyze-repo.sh` does not exist, run the full bootstrap from the `/dsit-metrics-baseline` skill first.

   If `.claude/metrics/bin/health-score.sh` does not exist, create it:
   ```bash
   mkdir -p .claude/metrics/bin .claude/metrics
   cat > .claude/metrics/bin/health-score.sh << 'SCRIPTEOF'
   <paste the entire contents of scripts/health-score.sh here>
   SCRIPTEOF
   chmod +x .claude/metrics/bin/health-score.sh
   ```
   The script computes 4 sub-scores using windowed git log queries (--since/--until for non-overlapping week buckets), calculates a composite 0-100 health score, and outputs all values as key=value pairs.

2. **Run health analysis**:
   ```bash
   eval "$(bash .claude/metrics/bin/health-score.sh)"
   ```

3. **Display health scorecard**:

   Use a text-based gauge for the overall score and each component:

   ```
   Repo Health Score
   =================

   Overall: <HEALTH_SCORE>/100  <gauge bar>

   Components:
     Commit Frequency:     <FREQ_SCORE>/100  <gauge>
       (<AVG_COMMITS_PER_WEEK> commits/week avg over 4 weeks)

     Contributor Diversity: <DIVERSITY_SCORE>/100  <gauge>
       (<RECENT_CONTRIBUTORS> of <TOTAL_CONTRIBUTORS> contributors active in last 30 days)

     Code Churn:           <CHURN_SCORE>/100  <gauge>
       (<HIGH_CHURN_FILES> files with high churn in last 30 days)

     PR Velocity:          <VELOCITY_SCORE>/100  <gauge>
       (<AVG_PRS_PER_WEEK> PRs/week avg over 4 weeks)
   ```

   For gauge bars, use: `[████████░░]` style where filled blocks = score/10.

4. **Provide recommendations** for low scores (below 50):

   - Low Commit Frequency: "Consider breaking work into smaller, more frequent commits."
   - Low Contributor Diversity: "Most contributors are inactive. Consider onboarding or pairing sessions."
   - Low Churn Score (high churn): "Many files are being changed repeatedly. Consider refactoring hot spots."
   - Low PR Velocity: "Few PRs merged recently. Check for bottlenecks in code review."

   Only show recommendations for scores below 50.

5. **Save results**:
   ```bash
   DATE=$(date +%Y-%m-%d)
   cat > .claude/metrics/health-$DATE.json << EOF
   {
     "date": "$DATE",
     "overall": $HEALTH_SCORE,
     "commit_frequency": $FREQ_SCORE,
     "contributor_diversity": $DIVERSITY_SCORE,
     "churn_rate": $CHURN_SCORE,
     "pr_velocity": $VELOCITY_SCORE
   }
   EOF
   ```

6. Display the file path to the saved health report.
