# MGDV-805 — Simulator rounds kept apart

| Field | Value |
| :--- | :--- |
| **ID** | MGDV-805 |
| **Module** | MGDV-8 (Roadmap A1) |
| **Priority** | High |
| **Status** | Planned |
| **PRD** | [PRD §3 MGDV-8](../../context/PRD.md) |
| **Depends on** | — |

## User story

As **Rory**, I want **simulator rounds labelled and kept out of my course stats** so **my real numbers stay honest**.

## Acceptance criteria

1. A round started in SIM mode stores its play mode on `golf_rounds` (`course` or `simulator`).
2. Older rounds are inferred once: every shot has typed yardage and no GPS → simulator; otherwise course.
3. Round lists and the Scorecard show a **SIM** badge on simulator rounds.
4. Stats, trends, goals, strokes lost and the unofficial handicap estimate exclude simulator rounds by default.
5. A simulator-only stats view is available from My game.
6. Play mode syncs with the round (SYNC-007).

## Widget keys

- `round-mode-badge-sim`
- `my-game-sim-view`

Proposed names; Eunice confirms in the wireframes.

## Notes

Stat definitions: PRD §3 **MGDV-8**. Computed on the device; works offline.
