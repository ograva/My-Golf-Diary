# SHARD-CRSE-047: Edit stroke sheet

| Field | Value |
| :--- | :--- |
| **Shard ID** | CRSE-047 |
| **Module** | CRSE — On Course |
| **Story Ref** | CRSE-002 |
| **Priority** | High |
| **Status** | Completed |
| **Complexity** | M |
| **Depends On** | CRSE-046 |
| **Design** | Agent Store `docs/on-course-enhancements-plan.md` §8, §10 (final decisions 6, 9); [Wireframe_ShotEdit.md](../../context/designs/Wireframe_ShotEdit.md) |

## Description

Tapping a stroke on an open hole opens a bottom sheet that fixes the whole stroke: club, lie, aim, the penalties after it, paced yards on the green, and its position on the map. It replaces the club/lie dialog. Inserting a stroke is out of scope (later).

## Acceptance Criteria

- [x] `ShotEditSheet` (modal bottom sheet, `oncourse-edit-stroke-sheet`) replaces `ShotEditDialog`; finished holes stay read-only (review).
- [x] Club chips, recent clubs first (`oncourse-edit-stroke-club-chip-{id}`); lie chips (`oncourse-edit-stroke-lie-chip-{lie}`); aim chips on mapped FWY holes.
- [x] Penalty stepper (`oncourse-edit-stroke-penalty-step-up/down`, `-count`); Save applies the change through `incrementPenalties(…, shotId:)`, so hole penalties stay Σ stroke + hole-level.
- [x] On the green: paced chips (`oncourse-edit-stroke-putt-chip-{n}`) write `putt_distance_yards`; off the green the distance is derived only (read-only label) and a saved putt distance is cleared.
- [x] Move on map (`oncourse-edit-stroke-move`, projection holes, not SIM): saves, closes the sheets, banner "Tap the new position for stroke n" with cancel; the next map tap calls `moveShot`, which re-measures the stroke before and the moved stroke, then the sheet reopens.
- [x] Delete (`oncourse-edit-stroke-delete`) reads "Delete stroke" or "Delete stroke and its n penalties" and removes both.

## Test coverage

- [x] `test/on_course_edit_stroke_test.dart` — `moveShot` re-measures both segments; putt distance kept on green, cleared off it; SIM sheet edits club, lie, paced yards and penalties, then lowers a penalty and leaves the green.
- [x] `test/on_course_crse_036_test.dart` — Manual GPS: Move on map, banner, map tap moves the stroke and reopens the sheet.
- [x] `test/on_course_hole_test.dart` — save / delete through the new keys.
