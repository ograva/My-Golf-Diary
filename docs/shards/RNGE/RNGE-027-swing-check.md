# SHARD-RNGE-027: Swing check

| Field | Value |
| :--- | :--- |
| **Shard ID** | RNGE-027 |
| **Module** | RNGE — Range |
| **Story Ref** | RNGE-027 |
| **Priority** | High |
| **Status** | Completed |
| **Complexity** | L |
| **Depends On** | RNGE-022 |

## Description

A Range AppBar button opens a full-screen swing check. The golfer picks one gallery clip, the device transcodes it without audio, and Firebase AI returns one diary post. The video is not kept. This replaces the canceled barefoot / no-glove tab. It is not a fifth tab.

## Acceptance Criteria

- [x] `range-swing-check-btn` is a 48×48 icon before the diary book. Signed-out and anonymous golfers get the existing login sheet before the flow opens.
- [x] The guide shows two slots, `swing-check-angle-dtl` and `swing-check-angle-face`, plus `swing-check-privacy`. Expected drawings: `assets/images/swing_check_down_the_line.png` and `assets/images/swing_check_face_on.png`. Placeholders occupy those paths until Reuben replaces them.
- [x] `swing-check-pick-video` uses the gallery only. The encoder ladder prefers hardware WebCodecs, then software WebCodecs, then a short H.264 MP4 already under 12 MB. Anything else shows the one-line reject. No `ffmpeg.wasm` and no Cloud Function for video.
- [x] Audio is dropped. Inline `video/mp4` at or under 12 MB. A larger shrunk file uploads to `swing_checks/{uid}/{clipId}.mp4` and the object is deleted when the call ends.
- [x] The diary user row is the angle line only. The model row leads with the feel cue and keeps the breakdown behind `swing-check-breakdown`. A linked today session sets `range_evaluations.session_id`.
- [x] The fourth check in a device-local day is refused. A failed call returns the slot. No video column and no SQLite migration.

## Test coverage

- [x] **Unit/widget:** `golf_diary_app/test/swing_check_test.dart` covers frame fit, the encoder route, a video-only mux, post split, upload-then-delete, quota release, the daily cap, the Range button, the art slots, and the quota line.
- [x] **Integration (if needed):** Not required. Live Vertex video and browser proofs are still open and are not claimed by this shard.
- [x] **Keys:** `range-swing-check-btn` and the `swing-check-*` keys in `Wireframe_Range.md` §8.

## Dev notes

- Files: `golf_diary_app/lib/screens/swing_check_screen.dart`, `golf_diary_app/lib/range/swing_check_*.dart`, `golf_diary_app/lib/services/swing_check_*.dart`, `golf_diary_app/lib/widgets/swing_check_diary_body.dart`, `storage.rules`.
- Deploy storage rules separately: `firebase deploy --only storage`. Firestore rules do not change.
- Do not send the 250k diary thread with the video. Save and evaluate session stays local.
