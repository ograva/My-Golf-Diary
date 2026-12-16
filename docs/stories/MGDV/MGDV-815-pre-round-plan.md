# MGDV-815 — Pre-round plan from my bag

| Field | Value |
| :--- | :--- |
| **ID** | MGDV-815 |
| **Module** | MGDV-8 (Roadmap A2) |
| **Priority** | Low |
| **Status** | Planned |
| **PRD** | [PRD §3 MGDV-8](../../context/PRD.md) |
| **Depends on** | BAG-010, CRSE-041 |

## User story

As **Rory**, I want **a simple plan for each hole of a course I know** so **I pick the club that keeps me in play**.

## Acceptance criteria

1. For catalog courses with coordinates, a plan view lists each hole's par, length and a suggested tee club from My Bag average carry, leaving a full-swing approach.
2. On holes with map-pack markers or hazards, the suggestion prefers a club that stays short of them.
3. The golfer can change the club per hole; the plan is saved with the round.
4. On Course pre-selects the planned club for the tee shot.
5. Without bag averages, the view lists which clubs need Range data instead of guessing.

## Widget keys

- `round-plan-screen`
- `round-plan-hole-{n}-club`

Proposed names; Eunice confirms in the wireframes.

## Notes

Stat definitions: PRD §3 **MGDV-8**. Computed on the device; works offline.
