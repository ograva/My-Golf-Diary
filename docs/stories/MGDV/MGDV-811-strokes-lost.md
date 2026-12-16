# MGDV-811 — Where I lose strokes

| Field | Value |
| :--- | :--- |
| **ID** | MGDV-811 |
| **Module** | MGDV-8 (Roadmap A2) |
| **Priority** | High |
| **Status** | Planned |
| **PRD** | [PRD §3 MGDV-8](../../context/PRD.md) |
| **Depends on** | MGDV-801, MGDV-803, MGDV-812 |

## User story

As **Rory**, I want **to see which part of my game costs me the most strokes** so **I know what to practise**.

## Acceptance criteria

1. My game shows strokes lost per round in **Off the tee**, **Approach**, **Short game**, **Putting** and **Penalties**.
2. The comparison is the golfer's goal benchmark (MGDV-812) from a fixed table defined in the shard, not tour averages.
3. The biggest leak is highlighted with one sentence, for example *Putting costs you about 4 strokes a round against your break-90 goal*.
4. Needs at least 3 finished course rounds with stats; otherwise the MGDV-803 empty state.
5. Each area links to drill suggestions (MGDV-813).
6. Areas with too little data say *Not enough data* rather than showing zero.

## Widget keys

- `my-game-strokes-lost`
- `my-game-leak-{tee,approach,short,putting,penalties}`
- `my-game-top-leak`

Proposed names; Eunice confirms in the wireframes.

## Notes

Stat definitions: PRD §3 **MGDV-8**. Computed on the device; works offline.
