# MGDV-813 — Drill suggestions from my rounds

| Field | Value |
| :--- | :--- |
| **ID** | MGDV-813 |
| **Module** | MGDV-8 (Roadmap A2) |
| **Priority** | High |
| **Status** | Planned |
| **PRD** | [PRD §3 MGDV-8](../../context/PRD.md) |
| **Depends on** | MGDV-811, RNGE-003 |

## User story

As **Riley**, I want **the app to suggest Range drills for my biggest leak** so **my practice fixes what costs me strokes on the course**.

## Acceptance criteria

1. Each leak area maps to drill categories: Off the tee → *Driver & Tee Box*, *Shot Shaping & Start Line*; Approach → *Ball Striking & Low Point*, *Distance Wedges*; Short game → *Distance Wedges*; Putting → *Putting*. Penalties → *Pressure & Course Simulation*.
2. My game shows up to 3 drills for the top leak. Deleted drills are never suggested; the golfer's custom drills in those categories are.
3. Tapping a drill opens the Range tab with that drill selected (RNGE-003 flow).
4. The next saved range block that uses a suggested drill is noted in the diary as *practice for: Putting* (no model call).
5. Works offline.

## Widget keys

- `my-game-drill-{drillId}`
- `range-drill-from-suggestion`

Proposed names; Eunice confirms in the wireframes.

## Notes

Stat definitions: PRD §3 **MGDV-8**. Computed on the device; works offline.
