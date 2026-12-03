# SHARD-CRSE-042: Round Out/In and hole score chip

| Field | Value |
| :--- | :--- |
| **Shard ID** | CRSE-042 |
| **Module** | CRSE — On Course |
| **Story Ref** | CRSE-001, CRSE-004 |
| **Priority** | High |
| **Status** | Completed |
| **Complexity** | S |
| **Depends On** | CRSE-035, CRSE-036 |
| **Design** | Agent Store `docs/on-course-enhancements-plan.md` §5, §6, §10 (Reuben decisions D5, D6) |

## Description

The On Course header shows the round's front and back nine gross after the course name and par, and the hole row shows the hole's gross after the par chip. Once a hole is finished the chip shows the score name (Ace, Condor, Albatross, Eagle, Birdie, Par, Bogey, Double bogey, Triple bogey, then +n), or the signed difference when the name does not fit.

## Acceptance Criteria

- [x] Meta row (FWY `oncourse-top-overlay` row 2, SIM `_courseSummary`): `… · Out n` (`oncourse-round-out`) once a front-nine hole has strokes, `… · In n` (`oncourse-round-in`) once a back-nine hole has strokes. Gross only (strokes + penalties), no to-par; includes the hole in progress (`computeRoundTotals`). Custom courses show "Custom course · Out n". `oncourse-course-meta` text is unchanged.
- [x] Hole row: after `oncourse-par-summary`, `oncourse-hole-gross` shows strokes + penalties while the hole is in play (hidden at 0).
- [x] Finished hole (ends with a holed stroke, picked up, or play moved past it): `oncourse-hole-result` shows `scoreDescriptor(par, gross).long`, falling back to `.short` (+2 / E / -1) when it does not fit beside the yards; picked-up holes (`conceded = 1`) show `.short`. Under par fills `GolfPalette.positive`, over par `GolfPalette.negative`.
- [x] Follow-up (Reuben final decision 10): in Molave / System 36 rounds the finished hole adds its points after the name, "Birdie · 4 pts" (or "-1 · 4 pts" when narrow), via `holePoints` in `scoring_format.dart`. Gross rounds show no points.
- [x] No overflow at 360×740 (chip and yards scale down together).

## Test coverage

- [x] `test/score_descriptor_test.dart` — every name, ace on par 3/4/5, condor, +4 fallback.
- [x] `test/on_course_round_score_test.dart` — SIM Out counts the hole in progress, gross chip, Birdie after finishing; In on the back nine; FWY Out in the overlay and "+2" at 360 wide. Molave and System 36 points beside the name; `holePoints` unit test in `mgdv_601_scoring_formats_test.dart`.
