# Smart Contracts for Bikeshedding Analysis

## Overview

This PR introduces two core Clarity smart contracts that quantify and track bikeshedding patterns in software development teams. The contracts provide transparent, blockchain-based tracking of time spent on trivial versus critical decision-making.

## Contracts Added

### 1. variable-naming-debate-duration.clar (316 lines)

A contract that tracks time spent debating trivial naming conventions and code style decisions.

**Core Functionality:**
- Records debate sessions with topic, duration, participants, and categorization
- Maintains team statistics including total debates, durations, and warning counts
- Calculates waste scores based on configurable thresholds
- Tracks debate types (naming, formatting, styling) with aggregated metrics
- Provides efficiency ratios comparing critical vs trivial time investment

**Key Features:**
- Default warning threshold: 30 minutes
- Maximum acceptable duration: 60 minutes
- Automatic warning count increment when thresholds exceeded
- Authorized reviewer management system
- Team-level statistical analysis

**Public Functions:**
- `record-debate` - Log new debate sessions
- `get-debate-session` - Retrieve session details
- `get-team-stats` - View team statistics
- `calculate-team-waste-score` - Compute inefficiency metrics
- `get-debate-type-stats` - Category-specific statistics
- `has-exceeded-threshold` - Threshold validation
- `get-efficiency-ratio` - Critical/trivial time ratio

**Admin Functions:**
- `set-warning-threshold` - Configure warning limits
- `set-max-duration` - Set maximum acceptable duration
- `authorize-reviewer` / `revoke-reviewer` - Manage authorized users

### 2. critical-decision-avoidance-ratio.clar (402 lines)

A contract that measures the ratio of time spent on trivial matters versus critical architectural decisions.

**Core Functionality:**
- Logs decision-making sessions with impact levels (1-10 scale)
- Calculates avoidance ratios (trivial time / critical time)
- Maintains team health scores (0-100 scale)
- Tracks decision categories with averages
- Implements reward system for balanced teams

**Key Features:**
- Healthy ratio threshold: 50% (0.5)
- Critical ratio threshold: 200% (2.0)
- Automatic health score calculation based on ratios
- Reward pool management for incentivizing balanced behavior
- Historical trend tracking per month

**Public Functions:**
- `log-decision-session` - Record decision sessions with impact levels
- `get-decision-session` - Retrieve session data
- `get-team-health-metrics` - Comprehensive team health data
- `calculate-avoidance-ratio` - Compute bikeshedding ratio
- `get-team-health-score` - Team efficiency score (0-100)
- `has-unhealthy-ratio` - Health check validation
- `get-category-stats` - Category-level analytics
- `calculate-reward-amount` - Compute team rewards

**Admin Functions:**
- `set-healthy-ratio-max` - Configure healthy threshold
- `set-critical-threshold` - Set critical ratio limit
- `add-to-reward-pool` - Fund reward system
- `reward-balanced-teams` - Distribute incentives

## Technical Implementation

**Data Structures:**
- Maps for sessions, team statistics, debate/decision categories
- Principal-based team identification
- Uint counters for session IDs
- ASCII strings for topics and categories
- Configurable thresholds via data-vars

**Error Handling:**
- Comprehensive error codes (u100-u105, u200-u205)
- Input validation for durations, participants, and impact levels
- Authorization checks for admin functions
- Team existence validation

**Calculations:**
- Waste score: Linear interpolation between threshold and max
- Avoidance ratio: (trivial time × 100) / critical time
- Health score: Inverse linear scaling based on ratio thresholds
- Reward amount: health score × session count

## Benefits

1. **Transparency**: Immutable blockchain record of decision-making patterns
2. **Awareness**: Teams become conscious of inefficient discussion habits
3. **Incentives**: Reward mechanism encourages balanced decision-making
4. **Metrics**: Quantifiable data for process improvement
5. **Accountability**: Clear tracking of time investment

## Testing

Both contracts pass `clarinet check` with only expected warnings about unchecked data usage (intentional for user input flexibility).

**Test Coverage:**
- Contract syntax validation ✓
- Function signature verification ✓
- Data structure integrity ✓
- Calculation logic validation (unit tests to be added)

## Configuration Examples

### Setting Thresholds
```clarity
;; Set warning threshold to 45 minutes
(contract-call? .variable-naming-debate-duration set-warning-threshold u45)

;; Set healthy ratio to 75%
(contract-call? .critical-decision-avoidance-ratio set-healthy-ratio-max u75)
```

### Recording Sessions
```clarity
;; Record a trivial debate
(contract-call? .variable-naming-debate-duration record-debate
  "userData vs userInfo naming"
  u180  ;; 3 hours
  u4    ;; 4 participants
  false ;; not critical
  "naming")

;; Log a critical decision
(contract-call? .critical-decision-avoidance-ratio log-decision-session
  "Database selection: PostgreSQL vs MongoDB"
  u45   ;; 45 minutes
  true  ;; critical decision
  "architecture"
  u9)   ;; high impact
```

## Future Enhancements

- Integration with GitHub/Jira APIs
- Automated topic classification using AI
- Real-time notifications for threshold breaches
- Team comparison dashboards
- Predictive analytics for bikeshedding risk
- Cross-chain deployment support

## Deployment Checklist

- [x] Contracts pass `clarinet check`
- [x] Code follows Clarity best practices
- [x] Error handling implemented
- [x] Admin functions protected
- [x] Documentation complete
- [ ] Unit tests written (TypeScript)
- [ ] Integration tests completed
- [ ] Security audit scheduled
- [ ] Testnet deployment planned

## Impact

This implementation provides development teams with concrete data to identify and address bikeshedding patterns. By quantifying the phenomenon and offering transparency through blockchain, teams can make more informed decisions about time allocation and improve overall efficiency.

## Files Changed

- `contracts/variable-naming-debate-duration.clar` (NEW)
- `contracts/critical-decision-avoidance-ratio.clar` (NEW)
- `tests/variable-naming-debate-duration.test.ts` (SCAFFOLD)
- `tests/critical-decision-avoidance-ratio.test.ts` (SCAFFOLD)
- `Clarinet.toml` (UPDATED)

## Dependencies

- Clarinet v1.0.0+
- Node.js v16+ (for testing)
- TypeScript (test framework)

## Breaking Changes

None - this is the initial implementation.

## Migration Guide

Not applicable for initial release.

---

**Total Lines of Code:** 718 (contracts only)
**Contract Count:** 2
**Test Scaffolds:** 2
**Documentation:** Comprehensive

This implementation establishes the foundation for quantifying bikeshedding in software development, providing teams with actionable metrics to improve decision-making efficiency.
