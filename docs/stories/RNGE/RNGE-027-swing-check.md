# RNGE-027 — Swing check

| Field | Value |
| :--- | :--- |
| **ID** | RNGE-027 |
| **Module** | RNGE |
| **Priority** | High |
| **Status** | Shipped |
| **Shard** | [RNGE-027-swing-check.md](../../shards/RNGE/RNGE-027-swing-check.md) |
| **PRD** | [PRD §3](../../context/PRD.md) MGDV-7 |

## User story

As **Riley**, I want to pick a short swing clip from my gallery and get one feel cue in the diary, without keeping the video.

## Acceptance criteria

1. Range AppBar `range-swing-check-btn` opens a full-screen flow. The shell stays four tabs.
2. The guide shows down-the-line and face-on slots. File names stay `assets/images/swing_check_down_the_line.png` and `assets/images/swing_check_face_on.png`.
3. Gallery pick only. The device drops audio and shrinks the clip. The model call is inline under 12 MB, or a `gs://` object that is deleted.
4. One diary post: feel cue and summary in front, breakdown behind a closed disclosure. Optional link to today's range session.
5. Three successful checks per durable account per day. Anonymous accounts do not run a check.

## Widget keys / telemetry

- `range-swing-check-btn`
- `swing-check-privacy`
- `swing-check-angle-dtl`
- `swing-check-angle-face`
- `swing-check-pick-video`
- `swing-check-feel-cue`
- `swing-check-breakdown`

## Notes

Replaces the canceled barefoot / no-glove tab. Reuben replaces the two PNGs in place. The build does not wait on those drawings. Save and evaluate session still does not call the model.
