# MGDV-802 — Quick stat entry on the Scorecard

| Field | Value |
| :--- | :--- |
| **ID** | MGDV-802 |
| **Module** | MGDV-8 (Roadmap A1) |
| **Priority** | High |
| **Status** | Planned |
| **PRD** | [PRD §3 MGDV-8](../../context/PRD.md) |
| **Depends on** | MGDV-801 |

## User story

As **Blake**, I want **to tap fairway and putts per hole** so **I get stats without tracking every shot by GPS**.

## Acceptance criteria

1. The hole editor adds **Fairway**: Hit / Left / Right / Short (par 4 and 5 only) and **Putts** (0–6).
2. Greens in regulation is derived from strokes and putts (strokes − putts ≤ par − 2), never typed.
3. When GPS shots exist for that hole, they win: the quick fields show the shot-derived values, read-only, with a one-line note.
4. Both fields are optional; empty means *not recorded*, not zero.
5. Values are stored on `round_scores` and sync with it (Watson: new columns).
6. Entry takes no more than two taps per hole and fits the cart view (SCOR-004).

## Widget keys

- `scorecard-hole-fairway-{hit,left,right,short}`
- `scorecard-hole-putts`

Proposed names; Eunice confirms in the wireframes.

## Notes

Stat definitions: PRD §3 **MGDV-8**. Computed on the device; works offline.
