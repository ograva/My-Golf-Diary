# Wireframe — Edit stroke

| Field | Value |
| :--- | :--- |
| **Widget** | `ShotEditSheet` in `fairway_tracker_screen.dart` |
| **Stories** | [CRSE-002](../../stories/CRSE/CRSE-002-shot-capture-dual-mode.md) |
| **Shard** | [CRSE-047](../../shards/CRSE/CRSE-047-edit-stroke.md) |
| **Status** | As built (CRSE-047 replaced the old `ShotEditDialog`) |

## 1. Screen purpose

Fix one stroke on an open hole without leaving the map: club, lie, aim, the penalties that followed it, paced yards on the green, and where it was played from. Delete removes the stroke and its penalties. Finished holes open in review and cannot be edited.

## 2. Mobile layout

```
┌─────────────────────────────┐
│            ───              │  drag handle
│ Stroke 2                    │
│ Club                        │
│ [7 Iron] 8 Iron  PW  Driver…│  recent first, then the bag
│ Lie                         │
│ Tee  Fairway [Rough] Sand … │
│ Distance                    │
│ 142 yds                     │  off the green: derived, read-only
│ ─ or, on the green ─        │
│ Paced to the hole           │
│ 1 2 [3] 4 5 6 8 10 12 15 20+│
│ Penalties after this stroke │
│ (−)  1  (+)                 │
│ Aim  ◀ L  [●]  R ▶          │  mapped holes, not SIM
│ [ 📍 Move on map ]          │  projection holes, not SIM
│ Delete stroke …   [ Save ]  │
└─────────────────────────────┘
```

Modal bottom sheet, scroll-controlled. Save is the filled button. Delete is a red text button; its label names the penalties it removes ("Delete stroke and its 2 penalties").

**Move on map:** saves the draft and closes every sheet. A banner reads "Tap the new position for stroke n" with a close (cancel) button. The next map tap moves the stroke's start, re-measures the stroke before it (it now ends there) and the stroke itself (to the next start), then reopens this sheet on the moved stroke.

## 3. Larger screens

Same sheet, Material bottom-sheet max width.

## 4. Widget inventory

`showModalBottomSheet`, `ChoiceChip`, `IconButton` stepper, `OutlinedButton.icon` (Move), `TextButton`, `FilledButton`.

## 5. Interaction & state map

| Action | Result |
| :--- | :--- |
| Save | Writes club, lie, aim, paced yards (green only; cleared off it) and the penalty change on this stroke; hole penalties keep the stroke total plus hole-level penalties |
| Delete | Removes the stroke and its penalties, renumbers strokes, syncs the hole |
| Move on map | Save, then placement mode; map tap → `moveShot` → refresh → sheet reopens |
| Cancel move | Banner close; nothing moves |
| Dismiss | Drag down / back; no write |

## 6. UX flow

```mermaid
flowchart TD
  row[Tap stroke row] --> sheet[Edit stroke]
  sheet --> save[Save]
  sheet --> del[Delete stroke + its penalties]
  sheet --> move[Move on map]
  move --> banner[Tap the new position]
  banner --> tap[Map tap: moveShot + re-measure]
  tap --> sheet
  save --> hud[Hole refreshes]
  del --> hud
```

## 7. Key map

| Element | ValueKey | Widget |
| :--- | :--- | :--- |
| Sheet | `oncourse-edit-stroke-sheet` | `Padding` root |
| Club | `oncourse-edit-stroke-club-chip-{clubId}` | `ChoiceChip` |
| Lie | `oncourse-edit-stroke-lie-chip-{lie}` | `ChoiceChip` |
| Paced yards | `oncourse-edit-stroke-putt-chip-{n}` | `ChoiceChip` (green only) |
| Derived distance | `oncourse-edit-stroke-distance` | `Text` (off the green) |
| Penalty − / + | `oncourse-edit-stroke-penalty-step-down` / `-step-up` | `IconButton` |
| Penalty count | `oncourse-edit-stroke-penalty-count` | `Text` |
| Aim | `oncourse-aim-{left,center,right}` | `ChoiceChip` |
| Move on map | `oncourse-edit-stroke-move` | `OutlinedButton.icon` |
| Move banner | `oncourse-edit-stroke-move-banner` | FWY banner |
| Cancel move | `oncourse-edit-stroke-move-cancel` | `IconButton` |
| Delete | `oncourse-edit-stroke-delete` | `TextButton` |
| Save | `oncourse-edit-stroke-save` | `FilledButton` |
