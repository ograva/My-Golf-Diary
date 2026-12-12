# MGDV-814 — Round review in the diary

| Field | Value |
| :--- | :--- |
| **ID** | MGDV-814 |
| **Module** | MGDV-8 (Roadmap A2) |
| **Priority** | Medium |
| **Status** | Planned |
| **PRD** | [PRD §3 MGDV-8](../../context/PRD.md) |
| **Depends on** | MGDV-801, MGDV-811, MGDV-813, RNGE-004 |

## User story

As **Rory**, I want **a short review in my diary after each round** so **my diary connects the course and the range**.

## Acceptance criteria

1. Finishing a course round writes one diary context note: score vs goal, the five stats, the top leak, and the suggested drill titles.
2. No model call. The golfer can ask the coach about it with **Send** (RNGE-004 policy).
3. Not written for simulator rounds unless the golfer asks from the round card.
4. Editing the round later does not write a second note.
5. The coach prompt context includes the latest stats summary, so composer replies can cite it.

## Widget keys

- `round-stats-add-to-diary` (simulator rounds only)

Proposed names; Eunice confirms in the wireframes.

## Notes

Stat definitions: PRD §3 **MGDV-8**. Computed on the device; works offline.
