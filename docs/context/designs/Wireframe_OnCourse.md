# Wireframe — On Course · Course mode (map-first HUD)

| Field | Value |
| :--- | :--- |
| **Widget** | `FairwayTrackerScreen` (`_simulator == false`) |
| **Stories** | [CRSE-001](../../stories/CRSE/CRSE-001-active-round-context.md)–[006](../../stories/CRSE/CRSE-006-stylized-hole-map.md), [CRSE-009](../../stories/CRSE/CRSE-009-fwy-map-overlays.md), [CRSE-036](../../stories/CRSE/CRSE-036-fwy-map-shell.md), [CRSE-005](../../stories/CRSE/CRSE-005-live-pin-distance.md), [MGDV-202](../../stories/MGDV/MGDV-202-skill-tier-settings.md) |
| **Persona** | Rory — log between swings, phone out for a few seconds |
| **Status** | **Shipped** — FWY map-background shell (CRSE-036) |
| **AppBar title** | **On Course** |
| **Companion** | [Wireframe_OnCourse-Simulator.md](./Wireframe_OnCourse-Simulator.md) · [Flow_OnCourse-Modes.md](./Flow_OnCourse-Modes.md) |

## 1. Screen purpose

Capture each **fairway stroke** with **club, lie, aim**, and **GPS at the ball** while a **satellite / cached map HUD** shows the hole line, **path markers**, and stroke polyline. **Yards to the next marker** (or **to pin** when only tee+green exist) stays readable in the header chip. Penalties, mulligans, concede, and finish-hole stay on this screen. **Simulator** logging is a separate layout — [Wireframe_OnCourse-Simulator.md](./Wireframe_OnCourse-Simulator.md).

## 2. Mobile layout (FWY map shell — as built)

Full-bleed `FwyHoleMap` under scrim overlays. **Top gradient band** (`oncourse-top-overlay`) holds course, mode toggle, hole stepper, distance / GPS badges. **Side rail** (`oncourse-side-rail`) is vertical `FwyRailTile`s for Club, Lie, Aim (mapped holes), Penalty, Mulligan. **Bottom dock** (safe area): shots **peek** row + single **Record shot at ball** filled button.

```
┌─────────────────────────────┐
│ [⋮] On Course  [book][acct] │  book = diary-entry-on-course
│▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓│  top overlay (map scrim)
│ Course · H7 · Par 4 · 168y  │  oncourse-top-overlay
│ [Live][Manual]  badges…     │  oncourse-gps-live / manual
│                    ┌─Club─┐ │
│     MAP (full)     │ Lie  │ │  oncourse-side-rail
│     FwyHoleMap     │ Aim  │ │
│                    │ Pen++│ │
│▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓│  bottom scrim gradient
│ Shots this hole (3) ⌃       │  oncourse-shots-peek → sheet
│ [ Record shot at ball    ]  │  oncourse-record-shot-btn
├─────────────────────────────┤
│ Bag │ Range │ ● On Course │… │
└─────────────────────────────┘
```

- **Write in the diary** with the header book icon only (`diary-entry-on-course`, `Icons.auto_stories_outlined`, 48dp, immediately left of the account avatar). The leading ⋮ is round tools (invite caddy, concede, finish, GPS, rail side). It does not list Diary. There is no right-edge swipe.
- **Course name** (`oncourse-course-summary`) opens the shared **Course** dialog, the same control as Scorecard ([Wireframe_NewRound.md](./Wireframe_NewRound.md)). Save writes the name, format, double eagle, rating, and slope onto the active round. Cancel writes nothing.
- **Map** is always the body in FWY mode (`oncourse-map-background`). Overlays use `fwyOverlayText` / `fwySurface` ([`fwy_overlays.dart`](../../../golf_diary_app/lib/widgets/fwy_overlays.dart)).
- Manual GPS with no confirmed pin shows `oncourse-manual-hint` (“Tap the map where your ball is”) about three rows above the tee marker (`oncourse-tee-marker`), clear of the triangle.
- **Carry mark** (Aim mode): a 30° arc at the selected club's carry distance, centred on the golfer's aim. With no aim set, the arc faces the hole, or the nearest marker toward the hole when the pin is not the target. Closing the aim banner (`oncourse-aim-mode-close`, or tapping Aim again) hides only that banner. The carry arc (`oncourse-aim-ring`), aim reticle (`oncourse-aim-target`), and aim path (`oncourse-aim-path`) stay on the map until the next **Record** (the new ball position), a long-press reset to the pin, or a hole change. Dismiss does not clear the aim.
- **Open trace:** After Record, the solid line from the previous stroke to the current ball is drawn as soon as that ball is set — the next Live GPS fix, or a Manual map tap that places the pin somewhere other than the last stroke. It does not wait for another control or the next Record. `oncourse-track-live` marks that open end. A stale Manual pin still sitting on the last stroke does not draw it.
- **Plan shot** via rail tiles → bottom sheets for club, lie, and aim. Choosing a club opens the lie sheet next, including a mid-hole club change. Dismissing the club sheet without a choice leaves lie closed. Record stays a separate tap. GPS runs on Record only.
- **Shots sheet** (`oncourse-shots-sheet`) lists `oncourse-shot-row-{n}`; overflow menu holds Concede / Finish ([CRSE-003](../../stories/CRSE/CRSE-003-penalties-mulligans-concede.md)).
- Badges: stand-in yards, line-only, map download (`oncourse-map-download`).

### Skill tier density

[MGDV-202](../shards/MGDV/MGDV-202-golfer-profile-skill-tier.md) · [MGDV-203](../shards/MGDV/MGDV-203-range-bag-progressive-disclosure.md).

| Element | Beginner | Amateur | Seasoned pro |
| :--- | :--- | :--- | :--- |
| Map markers | Tee, flag, your ball only | + fairway markers | + aim cone on last shot |
| Distance chip | **to green** one number | **to marker** with chevron when waypoints exist | Both marker + pin line |
| Aim wedge | Hidden (defaults center) | L / R icons | Full L · center · R + compass hint |
| Shot list rows | Club + stroke # | + lie + yards | + lat quality / edit affordance |
| Footer penalties | Concede + Finish only | + Mulligan | Full penalty row |
| Copy | "Yards left" | "Yds to marker" | "168 yds · M2" |

Simulator tier table: [Wireframe_OnCourse-Simulator.md](./Wireframe_OnCourse-Simulator.md) § Skill tier density.

### Implementation notes (`fairway_tracker_screen.dart`)

| Area | Shipped behavior |
| :--- | :--- |
| Layout | `Stack`: map → scrims → overlay → rail → dock |
| SIM branch | Separate scroll HUD — [Wireframe_OnCourse-Simulator.md](./Wireframe_OnCourse-Simulator.md) |
| Record CTA | Single filled green button; spinner when `_busy` |
| Finish / Gimme | Hole number opens `oncourse-hole-sheet`, where Finish Hole and Gimme live. Overflow and the double-par chip stay. They are not on the always-visible dock |

### GPS and sync states (required)

| State | UI |
| :--- | :--- |
| Idle | Record enabled if round and club exist |
| Locating | Spinner **on record button** only; distance chip may show "Reading location…" |
| Permission denied / deniedForever | Banner in footer rail: "Location is off for shot tracking." Action **Open settings** |
| Position null after grant | Snackbar "Couldn't read location. Shot not saved." |
| Unmapped course or hole | No distance chip; vector map only — **no error** |
| Sync, Firebase absent | Snackbar "Firebase not configured — local data is saved on device" |
| Sync success | Snackbar "Synced {n} records to cloud" |
| Bootstrap failure | `oncourse-bootstrap-banner` |

## 3. Larger screens

≥600dp: map in the **right** column (flex 3); header stats + footer rail (plan shot, record, penalties) in **left** column max 420dp. Phone layout unchanged.

## 4. Widget inventory

| Widget | Role |
| :--- | :--- |
| `AppBar` + actions | Leading ⋮ for round tools; trailing book icon (`diary-entry-on-course`) then account avatar |
| Header band | Venue, mode chips, hole stepper, distance chip |
| Map surface | Satellite/cache/vector + markers (`oncourse-hole-map`) |
| `ChoiceChip` | Mode, par, club, lie |
| Aim wedge | `SegmentedButton` or icon toggle group |
| `FilledButton` | Record shot at ball |
| `OutlinedButton` | Penalties, mulligan, concede, finish |
| `ListTile` | Shots this hole |
| `MaterialBanner` | Permission / bootstrap |
| `SnackBar` | Sync, GPS, map pack |
| `CircularProgressIndicator` | Record button busy |
| `LinearProgressIndicator` | Map pack download |

## 5. Interaction & state map

| Action | Result |
| :--- | :--- |
| Catalog course pick | Hole pars, 9/18 count, marker layout when coords exist |
| Par chip | Updates hole row when score row exists |
| Aim wedge | Stores aim on next `ShotRecord` (L/center/R) |
| Close aim banner | Banner hides. Carry arc, reticle, and aim path stay until Record |
| Set ball after Record | Live GPS fix or Manual tap draws `oncourse-track-live` from the last stroke immediately |
| Club chosen | Sets the club, then opens the lie sheet (`oncourse-lie-sheet`), including mid-hole. On the first-shot setup strip, a club choice advances to the lie step instead of stacking a second sheet. Dismissing the club sheet without a choice does not open lie. Record is unchanged until its own tap |
| Record | GPS or pin → shot row + polyline; strokes = shot count; aim overlay clears |
| Penalty / mulligan / concede | Same as PRD CRSE-003 |
| Hole number | Opens `oncourse-hole-sheet`: hole chips, plus **Finish Hole** / **Finish Round** and **Gimme** |
| Finish hole (&lt; max) | From that sheet (or overflow): saves the last stroke at the set position, then next hole, lie **tee**, catalog par |
| Finish round (final hole) | Snackbar "Round saved on this device" |
| Vector chip | Swap satellite off; keep markers + shots |
| New shot saved | Map overlay updates without navigation |
| Diary book icon | Opens `SwingDiarySheet`. Only write entry on this screen |

## 6. UX flow

High-level loop: [Flow_OnCourse-Modes.md](./Flow_OnCourse-Modes.md) §4.

```mermaid
flowchart TD
  boot[Bootstrap round] --> map[Map HUD ready]
  map --> plan[Club · lie · aim]
  plan --> rec[Record at ball]
  rec --> perm{Permission?}
  perm -->|denied| banner[Permission banner]
  perm -->|granted| gps[GPS read]
  gps -->|fail| snack[Snackbar]
  gps -->|ok| overlay[Shot on map + list]
  map --> fin{End hole?}
  fin --> next[Next hole]
```

## 7. Key map

| Element | ValueKey | Widget |
| :--- | :--- | :--- |
| Sync (legacy) / account | `oncourse-sync-btn` / account menu keys | `IconButton` |
| Swing diary | `diary-entry-on-course` | `IconButton` (`Icons.auto_stories_outlined`) |
| Course row | `oncourse-course-summary` | `InkWell` opens the shared course dialog |
| Course name field | `oncourse-course-name-field` | `VenueNameField` inside that dialog |
| Mode | `oncourse-mode-course` `oncourse-mode-simulator` | `ChoiceChip` |
| Hole stepper | `on-course-hole-previous` `on-course-hole-label` `on-course-hole-next` | `IconButton` / `Text` |
| Yards to pin | `on-course-distance-to-hole` | `Text` (Roboto Mono) |
| Round Out / In (CRSE-042) | `oncourse-round-out` `oncourse-round-in` | `Text` after `oncourse-course-meta`: ` · Out n` / ` · In n`, gross incl. hole in progress, no to-par |
| Hole score (CRSE-042) | `oncourse-hole-gross` (in play) / `oncourse-hole-result` (finished) | Pill after the par chip: gross, then the score name (Birdie, Bogey, Double bogey …) or +/- when the name does not fit; Molave / System 36 rounds add points ("Bogey · 2 pts") |
| Yards to marker | `oncourse-yards-to-marker` | `Text` |
| Map surface | `oncourse-map-background` | `FwyHoleMap` |
| Tee marker | `oncourse-tee-marker` | Tee point on the map |
| Manual pin hint | `oncourse-manual-hint` | Banner about three rows above the tee |
| Top overlay | `oncourse-top-overlay` | `DecoratedBox` + gradient |
| Side rail | `oncourse-side-rail` | Column of `FwyRailTile` |
| Club / lie / aim on rail | `oncourse-club-summary` … `oncourse-aim-summary` | `FwyRailTile` |
| Shots peek | `oncourse-shots-peek` | `InkWell` |
| Shots sheet | `oncourse-shots-sheet` | Modal sheet |
| Map download | `oncourse-map-download` | `LinearProgressIndicator` |
| Aim left / center / right | `oncourse-aim-left` `oncourse-aim-center` `oncourse-aim-right` | `SegmentedButton` slots |
| Par chips | `oncourse-par-chip-3` … `5` | `ChoiceChip` |
| Club sheet | `oncourse-club-sheet`, `oncourse-club-sheet-chip-{id}`, `oncourse-club-recent-{id}` | Bottom sheet from the Club rail tile. A choice opens the lie sheet, except while the first-shot setup strip is up, where it advances that strip to lie |
| Lie sheet | `oncourse-lie-sheet`, `oncourse-lie-chip-{lie}` | Bottom sheet from the Lie rail tile, and automatically after a club choice outside the setup strip |
| Green lie: paced yards to hole (MGDV-6-016) | `oncourse-putt-distance-picker`, `oncourse-putt-distance-chip-{1,2,3,5,7,10,15,20}` (20 shows "20+"), `oncourse-putt-distance-custom-chip`, `oncourse-putt-distance-custom-field`, `oncourse-putt-distance-custom-save` | Scrollable `ChoiceChip` row above Record Shot; custom `AlertDialog` (1–99 yds) |
| Record | `oncourse-record-shot-btn` | `FilledButton` |
| Penalty / mulligan / concede / finish | `oncourse-penalty-1-btn` … `oncourse-finish-hole-btn` | `OutlinedButton` |
| Holed | `oncourse-holed-btn` | `TextButton` |
| Shot row | `oncourse-shot-row-{strokeNumber}` | `ListTile` |
| Holing row subtitle (CRSE-043) | `oncourse-shot-row-{n}-finish` | "8 yds · Holed" |
| Stroke track (CRSE-043) | `oncourse-track-stroke-{n}` | Numbered dot per stroke; holed track ends at the flag |
| Open trace | `oncourse-track-live` | End of the solid line from the last stroke to the ball, drawn as soon as Live GPS or a Manual tap sets that ball |
| Aim banner close | `oncourse-aim-mode-close` | Closes the aim banner. Does not clear the aim |
| Aim carry arc | `oncourse-aim-ring` | Stays on the map after the banner closes, until Record |
| Aim reticle | `oncourse-aim-target` | Stays on the map after the banner closes, until Record |
| Aim path | `oncourse-aim-path` | Dashed ball→target. Stays on the map after the banner closes, until Record |
| Stroke penalties (CRSE-046) | `oncourse-rail-penalty` (label "Pen · S{n}"), `oncourse-penalty-step-up/down`, `oncourse-track-penalty-{n}` | Penalties attach to the last recorded stroke ("Penalty · stroke n"); before the first stroke they stay on the hole. Stroke row adds "+n pen"; map dot gets a red "+n" badge. Lie list no longer has Penalty |
| Edit stroke (CRSE-047) | `oncourse-edit-stroke-sheet`, `oncourse-edit-stroke-move`, `oncourse-edit-stroke-move-banner`, `oncourse-edit-stroke-move-cancel` (full map in [Wireframe_ShotEdit.md](./Wireframe_ShotEdit.md)) | Tap a stroke row on an open hole: bottom sheet with club, lie, aim, penalties, paced yards on the green (derived distance off it). Move on map closes the sheets, shows "Tap the new position for stroke n", moves the stroke on the next map tap, re-measures it and the stroke before, then reopens the sheet |
| First-shot setup (CRSE-045) | `oncourse-setup-strip`, `oncourse-setup-step-ball` / `oncourse-setup-on-tee`, `oncourse-setup-step-club` / `oncourse-setup-club-chip-{id}` / `oncourse-setup-club-suggested` / `oncourse-setup-club-more`, `oncourse-setup-step-lie` / `oncourse-setup-lie-chip-{lie}`, `oncourse-setup-skip` | Non-modal strip above the dock on a hole with no strokes, once per hole per session: Ball (Manual only; the ball starts on the tee) → Club (suggested + 3 nearest + More) → Lie (Tee preselected). A club choice on the strip or from More advances to the lie step. Dismissing More without a choice stays on the club step. After the strip is gone, a club choice from the rail opens the lie sheet. Record is enabled throughout and saves the defaults in 1 tap |
| Finish / Gimme (CRSE-044) | `oncourse-hole-sheet-finish`, `oncourse-hole-sheet-concede` | Tap the hole number (`on-course-hole-label`) to open `oncourse-hole-sheet`. **Finish Hole** (or **Finish Round**) and **Gimme** sit on that sheet, where Finish originally was. They are not on the always-visible dock: the peek row is the shots link only (36dp), plus the double-par Finish chip after that prompt is dismissed. Finish saves the last stroke from the set club, lie and ball position (paced yards on green); Gimme marks it given. Hidden while reviewing a finished hole. Overflow `oncourse-overflow-finish` / `oncourse-overflow-concede` do the same; SIM keeps `oncourse-finish-hole-btn` and `oncourse-concede-btn` on its own dock |
| Read-only finished hole (CRSE-043) | `oncourse-review-banner`, `oncourse-back-to-play-btn`, `oncourse-delete-finish-stroke` | Banner + dock button replacing Record; delete the holing stroke to reopen |
| Permission banner | `oncourse-location-banner` | `MaterialBanner` |
| Bootstrap banner | `oncourse-bootstrap-banner` | `MaterialBanner` |

Simulator-only keys: [Wireframe_OnCourse-Simulator.md](./Wireframe_OnCourse-Simulator.md) §7.

### Green lie putt distance (MGDV-6-016)

When the lie is **Green** (Course mode), a row `To hole (yds) [1] [2] [3] [5] [7] [10] [15] [20+] [Other]` sits above Record Shot in place of a GPS distance. Local players pace steps as yards. The pick is optional, cleared after Record Shot / Finish Hole or a lie change, and saved as `shots.putt_distance_yards`. Record Shot = a putt from that distance that did not drop; Finish Hole with a pick = the holed putt from that distance. A green shot saves even when GPS is unavailable.

## 8. Distance & unmapped rules (CRSE-005)

- Live stream **only** in Course mode on mapped holes (`hasHoleCoordinates`).
- Label **to pin** when no waypoint markers; **to marker** when Architecture exposes fairway marker coords.
- Simulator or unmapped: chip **not in tree** (no placeholder).

## 9. Map imagery (CRSE-006)

Default **satellite/cache** per [Wireframe_HoleMap.md](./Wireframe_HoleMap.md). Offline without pack: vector tee→green + shot dots; snackbar once per session. **Record** remains available on all states.

## 10. Legacy target notes (superseded layout)

Earlier v1.2 wireframe showed HUD card **above** selectors and an optional HUD/Map segmented control. v1.3 **Course** mode inverts that: **map-first**, footer rail for planning. Simulator keeps HUD-card layout in the companion wireframe.