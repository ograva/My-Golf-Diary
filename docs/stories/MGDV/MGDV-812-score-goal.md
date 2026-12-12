# MGDV-812 — Score goal: break 100, 90 or 80

| Field | Value |
| :--- | :--- |
| **ID** | MGDV-812 |
| **Module** | MGDV-8 (Roadmap A2) |
| **Priority** | High |
| **Status** | Planned |
| **PRD** | [PRD §3 MGDV-8](../../context/PRD.md) |
| **Depends on** | MGDV-803 |

## User story

As **Blake**, I want **to set a goal like breaking 90** so **the app tells me what that takes**.

## Acceptance criteria

1. A goal picker in My game: break 100 / break 90 / break 80 / no goal. Default from skill tier (beginner → 100, amateur → 90, seasoned pro → 80). Stored locally in `golfer_profile`.
2. The benchmark for the goal (greens, fairways, putts, penalties per round) is shown beside the golfer's averages.
3. Progress shows how many rounds in the window beat the goal score.
4. Changing the goal updates strokes lost (MGDV-811) immediately.
5. Copy never calls the goal or the benchmark a handicap (PRD §7 guardrail).

## Widget keys

- `my-game-goal`
- `my-game-goal-benchmark`
- `my-game-goal-progress`

Proposed names; Eunice confirms in the wireframes.

## Notes

Stat definitions: PRD §3 **MGDV-8**. Computed on the device; works offline.
