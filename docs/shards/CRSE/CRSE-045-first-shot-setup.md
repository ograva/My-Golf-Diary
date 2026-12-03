# SHARD-CRSE-045: First-shot setup strip and tee club suggestion

| Field | Value |
| :--- | :--- |
| **Shard ID** | CRSE-045 |
| **Module** | CRSE — On Course |
| **Story Ref** | CRSE-002 |
| **Priority** | High |
| **Status** | Completed |
| **Complexity** | M |
| **Depends On** | CRSE-036, CRSE-044 |
| **Design** | Agent Store `docs/on-course-enhancements-plan.md` §1, §10 (Reuben D1, D2; final decision 3) |

## Description

On a hole with no strokes, On Course preselects ball on the tee, a suggested tee club and the Tee lie, and shows a non-modal setup strip (ball → club → lie). Record stays a separate tap and is enabled throughout, so accepting the defaults is 1 tap (Live or Manual).

## Acceptance Criteria

- [x] `suggestTeeClub` (`lib/on_course/club_suggest.dart`): club yards = My Bag average, else range-trend median; clubs with neither and putters are excluded. Par ≥ 4 out of reach → longest club; else the shortest club within 5 yards of the distance; else the longest; none → no suggestion (club unchanged). The aim ring (`typicalClubYards`) is unchanged.
- [x] Distance: tee-to-pin from hole coordinates, else the stand-in length for the par.
- [x] Strip (`oncourse-setup-strip`) sits above the dock once per hole per session (round + course + hole) while the hole has no strokes; not in SIM, review, or aim mode. Manual starts at the ball step (map tap or "On tee" advances); Live starts at the club step. Club chips: suggested (`oncourse-setup-club-suggested`) plus the 3 nearest by yards, and More (club sheet). Picking a lie closes the strip; × (`oncourse-setup-skip`) hides it for the hole.
- [x] Manual mode: a hole with no strokes uses the tee as the ball position until the map is tapped, so Record is enabled at once.

## Test coverage

- [x] `test/club_suggest_test.dart` — bag over range, range fallback, exclusion, par 3 / par 4 / par 5 picks, no data.
- [x] `test/on_course_first_shot_setup_test.dart` — suggested club preselected and Record in 1 tap with Tee lie; club then lie closes the strip and Record saves them; skip.
- [x] `test/on_course_crse_036_test.dart` — Manual: Record enabled on a fresh hole with the pin on the tee.
