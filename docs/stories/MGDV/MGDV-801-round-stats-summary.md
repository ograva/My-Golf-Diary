# MGDV-801 — Round stats summary

| Field | Value |
| :--- | :--- |
| **ID** | MGDV-801 |
| **Module** | MGDV-8 (Roadmap A1) |
| **Priority** | High |
| **Status** | Planned |
| **PRD** | [PRD §3 MGDV-8](../../context/PRD.md) |
| **Depends on** | — |

## User story

As **Rory**, I want **my fairways, greens, putts, up-and-downs and penalties after a round** so **I know how I actually played**.

## Acceptance criteria

1. A finished round shows a stats card, opened from the Scorecard, using the stat definitions in PRD §3 MGDV-8.
2. Each stat shows made / of and a percentage: fairways x/14 on 18 holes with 14 par 4s and 5s, greens x/18, putts total and per hole, up-and-down x/y, penalties total.
3. Holes with no tracked strokes and no quick entry (MGDV-802) count as *not recorded*; the card says how many holes were not recorded.
4. Simulator rounds are labelled *Simulator* on the card and never counted as course rounds (MGDV-805).
5. Computed on the device from `round_scores` and `shots`; works offline and with Firebase down.
6. Reuses the definitions in `attest_stroke_stats.dart` (MGDV-6-016) so the attested PDF and the card always agree.

## Widget keys

- `scorecard-round-stats-btn`
- `round-stats-card`
- `round-stats-not-recorded`

Proposed names; Eunice confirms in the wireframes.

## Notes

Stat definitions: PRD §3 **MGDV-8**. Computed on the device; works offline.
