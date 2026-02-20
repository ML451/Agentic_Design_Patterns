# ADR: Attribution Tier — Horizon Slicer Architecture

## Status
**DECIDED — Pre-load all horizons at sector grain on refresh, filter in DAX.**

## Context

Page 2 uses `Attribution_Sector` with a horizon slicer (MTD/QTD/YTD/3M/1AM + UDH Total).
The core question: when a user changes the horizon on Page 2, how does the attribution data get resolved?

### Option A — Pre-load all horizons on refresh, filter in DAX
- EC calls fire once per horizon at refresh time (5–6 calls for 2FA alone).
- `2FA - Multi Horizon (Formatted)` combines all into one table with a `Horizon` column.
- DAX slicers filter on `[Horizon]` — no M re-execution at interaction time.

### Option B — On-demand re-execution against the API
- Single parameterized EC call pattern; M function takes horizon as a parameter.
- Slicer change triggers Power Query parameter update → re-execution of `fn_MultiPortAttribution`.
- Model stays lean (only one horizon loaded at a time).

## Decision

**Option A: Pre-load all horizons on refresh.**

### Rationale

1. **User experience.** Slicer interactions are instant (DAX filter, no refresh spinner). Option B forces a visible refresh on every slicer click — unacceptable for an interactive dashboard.

2. **Payload cost is bounded.** Attribution at sector grain is a small table (typically tens to low hundreds of rows per horizon). Multiplying by 5–6 horizons produces a combined table that's still well under 10K rows — trivial for the Vertipaq engine.

3. **M-layer simplicity.** Each horizon is a one-liner caller of `fnFormat2FA_Snapshot`. The combine step is a single `Table.Combine`. No parameter-driven re-execution logic, no query dependency chains that break when parameters change.

4. **DAX simplicity.** All measures on Page 2 use straightforward `CALCULATE(..., Horizon[Horizon] = SELECTEDVALUE(...))` filters. No `SWITCH` on parameter tables, no indirect lookups.

5. **Deterministic refresh.** All data loads at the same point in time. Option B can produce stale-vs-fresh mismatches if a user toggles horizons across a market close boundary.

### Consequences

- `fn_MultiPortAttribution` (and the 2FA patterns) are **static** — no horizon parameter. Each horizon gets its own raw query + formatted query.
- Refresh time increases linearly with horizon count (5–6 parallel EC calls). Acceptable given the small payload size.
- The `2FA - Multi Horizon (Formatted)` combined table is the single source for Page 2 DAX measures.

## M-Layer Implementation

The three query patterns that implement this decision are in `2FA_MultiPort_M_Patterns.pq`:

| Pattern | Query Name | Role |
|---------|-----------|------|
| A) UDH | `2FA - UDH (Formatted)` | Time-series subperiods + Total row |
| B) Snapshot | `fnFormat2FA_Snapshot` | Reusable function for MTD/QTD/YTD/3M/1AM |
| C) Combined | `2FA - Multi Horizon (Formatted)` | Union of all snapshots + UDH Total |

## Open Item

**Column naming confirmation needed:** Do the raw EC outputs expose the metric key column as `Args` or `Attribute`? Current patterns assume `Args`. If `Attribute`, the `unpivot_columns` exclude list and the `CleanMeta`/`Pivoted` steps need the column name swapped.
