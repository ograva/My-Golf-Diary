# MGDV-804 — On-course vs Range carry per club

| Field | Value |
| :--- | :--- |
| **ID** | MGDV-804 |
| **Module** | MGDV-8 (Roadmap A1) |
| **Priority** | Medium |
| **Status** | Planned |
| **PRD** | [PRD §3 MGDV-8](../../context/PRD.md) |
| **Depends on** | MGDV-805 |

## User story

As **Riley**, I want **to see how far each club goes on the course versus at the range** so **I club up or down with confidence**.

## Acceptance criteria

1. My Bag club detail shows **Range avg** and **Course avg** side by side, each with its sample count.
2. Course carry uses measured GPS segments only (5–400 yds, as in MGDV-6-016); putts, penalty drops and estimated segments are excluded.
3. A gap larger than 10% is highlighted with plain copy, for example *You hit 7-iron 12 yds shorter on the course*.
4. Fewer than 5 course shots for a club shows *Not enough course shots yet*.
5. Simulator carry is shown on its own line, never blended into either average.
6. Labels follow the skill tier (MGDV-203): beginner sees one *Usual* number per source.

## Widget keys

- `bag-club-carry-compare`
- `bag-club-carry-gap`

Proposed names; Eunice confirms in the wireframes.

## Notes

Stat definitions: PRD §3 **MGDV-8**. Computed on the device; works offline.
