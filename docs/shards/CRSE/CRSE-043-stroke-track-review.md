# SHARD-CRSE-043: Stroke track on every hole and read-only finished holes

| Field | Value |
| :--- | :--- |
| **Shard ID** | CRSE-043 |
| **Module** | CRSE — On Course |
| **Story Ref** | CRSE-004, CRSE-006, CRSE-009 |
| **Priority** | High |
| **Status** | Completed |
| **Complexity** | M |
| **Depends On** | CRSE-036, CRSE-042 |
| **Design** | Agent Store `docs/on-course-enhancements-plan.md` §3, §4, §10 (Reuben decision D4) |

## Description

The FWY map draws every recorded stroke of the hole in view, numbered by stroke number, with each segment's yards, and ends the track at the pin when the hole was holed. A hole that ends with its holing stroke is read-only; deleting that stroke reopens it.

## Acceptance Criteria

- [x] `buildStrokeTrack` (`lib/on_course/stroke_track.dart`) places every stroke: GPS strokes by projection, stand-in strokes by distance, strokes without a position fanned just short of the pin (drawn faint). Dots show `strokeNumber`; segment labels line up with the drawn segments.
- [x] A holed hole draws its last segment into the flag, labelled with the holing stroke's distance when known (paced yards on the green).
- [x] The live player dot and tail only show on the hole being played (`_holeNumber == _maxHole`, not read-only).
- [x] Read-only when the hole ends with a `Holed` stroke: `oncourse-review-banner` "Hole n finished · read-only"; Record and the green putt picker are replaced by `oncourse-back-to-play-btn` "Back to hole m" (disabled "Hole finished" on the last hole); rail Club / Lie / Aim / Pen / Mul tiles and the par chip are disabled; no yards readout, double-par banner, manual pin, or map taps; overflow and hole sheet drop Concede / Finish. SIM disables Record, Concede, Finish, selectors, and steppers.
- [x] Stroke rows on a read-only hole do not open the editor; the holing row (`oncourse-shot-row-{n}`) asks to delete it (`oncourse-delete-finish-stroke`). Deleting reopens the hole in place. A completed round shows "Round finished. Unlock it in Scorecard to edit." instead.
- [x] The holing row subtitle (`oncourse-shot-row-{n}-finish`) reads "8 yds · Holed" (or "Holed" when no distance was saved).

## Test coverage

- [x] `test/stroke_track_test.dart` — numbering with missing positions, aligned labels, stand-in, hole-out yards, `finishShotLabel`.
- [x] `test/on_course_review_test.dart` — finished hole shows the full track and is read-only; Back to hole; deleting the holing stroke reopens the hole.
