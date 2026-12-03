# SHARD-CRSE-046: Penalties on the stroke (DB v22); penalty lie retired

| Field | Value |
| :--- | :--- |
| **Shard ID** | CRSE-046 |
| **Module** | CRSE — On Course |
| **Story Ref** | CRSE-003 |
| **Priority** | High |
| **Status** | Completed |
| **Complexity** | M |
| **Depends On** | CRSE-044 |
| **Design** | Agent Store `docs/on-course-enhancements-plan.md` §7, §10 (Reuben D7, D8; final decisions 7, 8) |

## Description

Penalties are a count on the stroke after which they were taken. Deleting a stroke deletes its penalties. The `penalty` lie is removed.

## Acceptance Criteria

- [x] DB v22: `shots.penalty_strokes INTEGER NOT NULL DEFAULT 0`; `ShotRecord.penaltyStrokes`; synced (`_columns['shots']`).
- [x] Migration: `lie_type = 'penalty'` rows become `rough`; when the hole counted penalties, one is attributed to the stroke before each drop (up to the hole's count). Hole scores do not change. `ShotRecord.fromMap` maps a synced `penalty` lie to `rough`.
- [x] `round_scores.penalties` = Σ stroke penalties + hole-level ones. `incrementPenalties(…, shotId:)` moves both; without a stroke (Scorecard, Caddy) removals take hole-level penalties first, then the latest strokes'.
- [x] On Course: the rail Pen tile reads "Pen · S{n}" and the popover / SIM stepper "Penalty · stroke n" for the last recorded stroke; with no stroke yet, penalties are hole-level. Stroke rows add "+n pen"; the map dot shows a "+n" badge (`oncourse-track-penalty-{n}`).
- [x] `deleteShot` removes the stroke's penalties from the hole.
- [x] Lie lists drop Penalty.
- [x] Attested PDF: totals still from `round_scores`; payload version unchanged.

## Test coverage

- [x] `test/stroke_penalties_test.dart` — stroke penalties count on the hole, delete removes them, hole-level-first removal, row map round-trip and lie mapping, real v21 → v22 upgrade.
- [x] `test/on_course_stroke_penalty_test.dart` — SIM stepper targets stroke 1, "+2 pen" row, FWY "Pen · S1" and map badge, no Penalty lie.
