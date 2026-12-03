# SHARD-CRSE-044: Finish and Gimme at the set position; Pickup rename

| Field | Value |
| :--- | :--- |
| **Shard ID** | CRSE-044 |
| **Module** | CRSE — On Course |
| **Story Ref** | CRSE-003, CRSE-004 |
| **Priority** | High |
| **Status** | Completed |
| **Complexity** | M |
| **Depends On** | CRSE-043 |
| **Design** | Agent Store `docs/on-course-enhancements-plan.md` §2, §10 (Reuben D3, D6; final decisions 1, 2, 4, 5) |

## Description

Finish and Gimme are end-of-hole variants of Record. The golfer sets club, lie and ball position (and paced yards on the green) and taps one; it saves **one** stroke from there that ends in the hole. Gimme saves the same stroke marked `Gimme` (counted, not played). The 2 × par "Gimme" in Scorecard and Caddy is renamed **Pickup**. No result toast.

## Acceptance Criteria

- [x] FWY: Finish and Gimme appear only when the hole number is pressed (`oncourse-hole-sheet-finish`, `oncourse-hole-sheet-concede`), where Finish originally was. They are not on the always-visible dock; the peek row stays 36dp (shots only, plus the double-par Finish chip after that prompt is dismissed). Overflow Gimme/Finish call the same path; SIM `oncourse-concede-btn` reads Gimme.
- [x] The stroke uses the selected club and lie; position as Record (manual pin, live fix). Unlike Record, Finish never blocks on a missing fix: it saves the stroke without a position so the hole can always end. The previous stroke is closed to that position.
- [x] Off the green the stroke stores measured yards to the pin (stand-in: remaining yards); on the green, paced yards.
- [x] Gimme: `notes = 'Gimme'`, `round_scores.conceded` stays 0, gross = strokes + penalties. Stroke list shows "1 yd · Gimme" in a muted colour with a handshake icon; the header does not mention it. The hole is read-only after a gimme (`endsHole`).
- [x] Double-par pickup still saves no stroke.
- [x] Scorecard cart button, hole editor switch, scorecard grid and Caddy button read "Pickup" (keys unchanged).
- [x] Attested stats: a chip-in with a real club is not a putt; a gimme counts as a stroke and putt and in `gimmes`, not as a putt attempt in ranges.

## Test coverage

- [x] `test/finish_hole_holing_stroke_test.dart` — position / club / lie / to-pin yards, closed prior stroke, paced green finish, Gimme not conceded and final.
- [x] `test/attest_stroke_stats_test.dart` — gimme stroke stats; chip-in not a putt.
- [x] `test/on_course_finish_gimme_test.dart` — hole-number Finish from a GPS fix; Gimme ends the next hole; the stroke list labels it. Dock buttons are absent.
