# MGDV-803 — Stats over time (My game)

| Field | Value |
| :--- | :--- |
| **ID** | MGDV-803 |
| **Module** | MGDV-8 (Roadmap A1) |
| **Priority** | High |
| **Status** | Planned |
| **PRD** | [PRD §3 MGDV-8](../../context/PRD.md) |
| **Depends on** | MGDV-801, MGDV-805 |

## User story

As **Rory**, I want **my stats over my last 5, 10 or 20 rounds** so **I can see whether I am improving**.

## Acceptance criteria

1. A **My game** screen, opened from the Scorecard header, shows each stat's average over the chosen window of finished course rounds (5 / 10 / 20).
2. Each stat shows a trend arrow: this window vs the window before it.
3. A course filter limits the window to one course; 9-hole rounds are scaled per 18 holes and marked.
4. Simulator rounds are excluded unless the golfer turns them on.
5. With fewer than 3 finished rounds, an empty state says how many more rounds are needed.
6. Opens in under one second on 100 rounds on a mid-range Android phone.

## Widget keys

- `my-game-screen`
- `my-game-window`
- `my-game-course-filter`
- `my-game-include-sim`
- `my-game-empty`

Proposed names; Eunice confirms in the wireframes.

## Notes

Stat definitions: PRD §3 **MGDV-8**. Computed on the device; works offline.
