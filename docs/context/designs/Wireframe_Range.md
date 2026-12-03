# Wireframe — Range

| Field | Value |
| :--- | :--- |
| **Widget** | `RangeDrillScreen` |
| **Stories** | [RNGE-001](../../stories/RNGE/RNGE-001-club-shot-block.md)–[005](../../stories/RNGE/RNGE-005-session-log-compile.md), [RNGE-027](../../stories/RNGE/RNGE-027-swing-check.md) |
| **Persona** | Riley — hits several clubs & drills on the mat, then sits down to jot a session note, review the compiled summary, and read Vertex AI's evaluation |
| **Status** | Target v1.3 (aligned with as-built Range Drill Instructor + `RNGE-005` / `RNGE-004`) |
| **AppBar title** | **Range Drill Instructor** (as built) |

## 1. Screen purpose

Support the two distinct moments of a real range visit:

1. **Standing at the bay (Per-Club Block Capture — `RNGE-001`..`003`):** Pick a drill from the top-left header icon (`range-header-drills-btn`), select a club chip, tap **Hit Shot** up to 10 balls, enter `Min / Avg / Max` yards and a per-club **Swing Cue & Mechanics Note**, and tap **Save Drill Session**. Repeat across several clubs and drills. Each saved block updates that club's distance in My Bag and joins the **Active Visit Summary**.
2. **Sitting down after the bucket (Session Note, Summary Review & Evaluation — `RNGE-005` → `RNGE-004`):** When done hitting balls, the golfer sits down, sees the **Wrap Up Range Visit** card showing a live summary of the clubs and drills recorded in this visit, jots down an overall **Session Note** (`range-session-note-field` — never erased when switching club chips), and taps **Save and Evaluate Session** (`range-save-evaluate-session-btn`). This compiles the visit into a single `RangeSessionLogEntry` in SQLite and opens the **Session Summary & Vertex AI Evaluation** sheet ([`Wireframe_SwingDiary.md`](./Wireframe_SwingDiary.md)).

## 2. Mobile layout

```
┌─────────────────────────────────────────┐
│ [≡] Range Drill Instructor [🎬][📖][👤] │  drills · range-swing-check-btn · diary · avatar
├─────────────────────────────────────────┤
│ Driving range or simulator              │  VenueNameField
│ 3:1 Tour Tempo Rhythm           [Clear] │  active drill banner (when chosen)
│                                         │
│ Select club                             │
│ [Driver] [3 Wood] [7 Iron] [PW] …       │  48dp ChoiceChips (putter excluded)
│                                         │
│ ┌ 💡 Swing Cue & Mechanics Note ──────┐ │  amber-tinted card (per-club cue)
│ │ 3:1 Tour Tempo Rhythm               │ │  reloads on club switch or drill tap
│ └─────────────────────────────────────┘ │
│                                         │
│ Balls hit: 0 / 10 (tap total)  [ Hit ]  │  range-shot-total cycles 10→3→5→10
│ [ Min (Yds) ] [ Avg (Yds) ] [ Max (Yds)]│  tabular numeric inputs
│                                         │
│ [       Save Drill Session            ] │  saves 1 club block → joins visit
│                                         │
│ ── WRAP UP RANGE VISIT (RNGE-005) ───── │
│ ┌ 📝 Wrap Up & Session Review ────────┐ │  creamElevated / surfaceContainer
│ │ This visit so far (2 club blocks)   │ │  live preview before compiling
│ │ • 7 Iron · 10 shots · avg 155 yds   │ │    Cue: "3:1 Tour Tempo Rhythm"
│ │ • Driver · 10 shots · avg 242 yds   │ │    Drill: Simulated Fairway Corridor
│ │ ─────────────────────────────────── │ │
│ │ Session Note (overall thoughts)     │ │
│ │ ┌─────────────────────────────────┐ │ │  ValueKey('range-session-note-field')
│ │ │ Tempo felt much smoother with   │ │ │  3–4 lines, persists across club
│ │ │ mid-irons; driver still pushy…  │ │ │  chip switches & tab switches
│ │ └─────────────────────────────────┘ │ │
│ │                                     │ │
│ │ [ ✦ Save and Evaluate Session     ] │ │  ValueKey('range-save-evaluate-session-btn')
│ └─────────────────────────────────────┘ │
│                                         │
│ Session log                             │  ValueKey('range-session-log-title')
│ [This club]  [All clubs]                │
│ ┌ Compiled Session · Topgolf BGC ─────┐ │  ValueKey('range-session-log-list')
│ │ 11/11/2026 7:45 PM · 2 club blocks  │ │  ValueKey('range-compiled-session-{id}')
│ │ "Tempo felt much smoother…"         │ │
│ │ • 7 Iron: 10 shots · 148/155/162 yds│ │
│ │ • Driver: 10 shots · 225/242/255 yds│ │
│ │ [ View AI Evaluation › ]            │ │  reopens saved evaluation (no AI call)
│ └─────────────────────────────────────┘ │
└─────────────────────────────────────────┘
```

### Visual hierarchy: Per-Club Block vs. Post-Visit Sit-Down

- **Save Drill Session** (existing top section) logs a *single club block* while standing at the mat.
- **Wrap Up & Session Review** (`Card` in `surfaceContainer` with `hairline` border) sits directly below **Save Drill Session** and above the historical **Session log**. It gives the golfer a calm "sit down after the bucket" workspace:
  1. **This visit so far (`range-visit-summary-preview`):** Shows the uncompiled club blocks recorded during the current visit (club name, shots, min/avg/max in `GolfTextStyles.tabularNum`, per-club cue, and drill badge). If no blocks have been saved yet, shows subtle helper copy: *"Save one or more club blocks above, or jot a quick session note below."*
  2. **Session Note (`range-session-note-field`):** Multi-line `TextField` (`minLines: 2, maxLines: 4`) labeled **Session Note** with hint *"How did the session feel overall? Ball flight, fatigue, takeaways…"*. Owned by `RangeDrillScreenState._sessionNoteController` so switching club chips **never** overwrites or clears it.
  3. **Save and Evaluate Session (`range-save-evaluate-session-btn`):** 56dp action button with `Icons.auto_awesome` (`✦`). If the golfer typed numbers into `Min / Avg / Max` (or tapped `Hit Shot`) for the current club and forgot to tap **Save Drill Session** first, tapping **Save and Evaluate Session** automatically flushes that pending club block first, compiles the visit into `range_sessions`, and opens the **Session Summary & Vertex AI Evaluation** sheet.

## 3. Larger screens

≥600dp: Club block capture on the left column; **Wrap Up & Session Review** card and **Session log** on the right column.

## 4. Widget inventory

| Widget | Role |
| :--- | :--- |
| `IconButton` leading (`range-header-drills-btn`) | Opens `PracticeDrillSheet` (`RNGE-003`) |
| `IconButton` trailing (`diary-entry-range`) | Opens `SwingDiarySheet` (`RNGE-004`). Always shown, left of the account avatar |
| `VenueNameField` | Driving range or simulator autocomplete |
| Horizontal `ChoiceChip` | Non-putter clubs |
| `Card` (amber tint) + `TextField` | Per-club **Swing Cue & Mechanics Note** (`_notesController`) |
| `InkWell` | **Balls hit** label (`range-shot-total`; tap cycles 10 → 3 → 5 → 10) |
| `ElevatedButton.icon` | **Hit Shot** (increments counter up to total) |
| `TextField` × 3 | `Min (Yds)`, `Avg (Yds)`, `Max (Yds)` |
| `ElevatedButton` | **Save Drill Session** (records single club block) |
| `Card` (`range-visit-wrapup-card`) | Post-drill sit-down card containing active visit preview, session note, and compile CTA |
| `TextField` (`range-session-note-field`) | Visit-level personal review note (`_sessionNoteController`) |
| `FilledButton.icon` (`range-save-evaluate-session-btn`) | **Save and Evaluate Session** — compiles `range_sessions` and opens evaluation |
| `FilterChip` × 2 | `This club` (`range-log-this-club`) / `All clubs` (`range-log-all`) |
| `RangeSessionLog` (`range-session-log-list`) | Displays compiled `RangeSessionLogEntry` cards and standalone `RangeDrillLog` tiles |

## 5. Interaction & state map

| State | UI behavior |
| :--- | :--- |
| Switch club chip | Updates selected club and reloads `_notesController` from `club.swingNotes`. **`_sessionNoteController` (`range-session-note-field`) is untouched.** |
| Tap drill title in `PracticeDrillSheet` | Sets `_selectedDrill`, copies drill title into `_notesController` (per-club cue), and closes sheet. |
| Tap **Use this drill** in `PracticeDrillSheet` | Sets `_selectedDrill` without overwriting `_notesController`, and closes sheet. |
| Tap **Save Drill Session** | Saves `RangeDrillLog` (`session_id = NULL`), updates club stats in My Bag, appends the block to **This visit so far**, resets counter and min/avg/max fields. |
| Tap **Save and Evaluate Session** with blocks or session note | Flushes any unsaved club block input first → writes compiled `range_sessions` row + links `range_drills.session_id` → clears `_sessionNoteController` → snackbar *"Session log saved. It is stored for later evaluation."* → opens Swing diary and posts “How did I do in my last range session?” once for that session (coach context is that session, plus its evaluation after the reply is stored). Tapping again with nothing new to save does not post a second time. |
| Tap **Save and Evaluate Session** when completely empty | No uncompiled blocks, no pending block numbers, and blank session note → snackbar *"Log a club block or write a session note before saving the session."* |
| Filter `This club` vs `All clubs` | `All clubs` shows all compiled session cards and standalone blocks. `This club` filters compiled session cards to those containing the selected club ( plus standalone blocks for that club). |

## 6. UX flow

See [`Flow_RangeSessionAndEvaluation.md`](./Flow_RangeSessionAndEvaluation.md) for the complete end-to-end Mermaid diagram from hitting balls to reviewing the compiled summary and reading Vertex AI's evaluation.

```mermaid
flowchart TD
  mat[At the mat: pick drill & club] --> block[Hit up to 10 + enter Min/Avg/Max & club cue]
  block --> saveBlock[Tap Save Drill Session]
  saveBlock -->|Next club in bag| mat
  saveBlock -->|Done hitting balls: sit down| sit[Review 'This visit so far' summary]
  sit --> note[Jot overall thoughts in Session Note]
  note --> compile[Tap Save and Evaluate Session]
  compile --> flush{Pending unsaved club inputs?}
  flush -->|Yes| autoSave[Auto-save pending club block] --> db[Compile & save range_sessions in SQLite]
  flush -->|No| db
  db --> log[Compiled card appears in Range Session Log]
  db --> diary[Open Swing diary and post the session question once]
```

## 7. Key map

| Element | ValueKey / Key | Widget |
| :--- | :--- | :--- |
| Shot total (tap) | `range-shot-total` | `InkWell` on "Balls hit: n / total" |
| Drills button | `range-header-drills-btn` | `IconButton` leading |
| Swing check | `range-swing-check-btn` | `IconButton` (`Icons.videocam_outlined`), 48×48, before the diary book. Opens the full-screen flow in §8. Not a fifth tab |
| Swing diary button | `diary-entry-range` | `IconButton` trailing (`Icons.auto_stories_outlined`, left of the avatar). Always visible. Not in an overflow |
| Active drill clear | `range-active-drill-clear` | `TextButton` |
| Wrap-up card | `range-visit-wrapup-card` | `Card` |
| Visit summary preview | `range-visit-summary-preview` | `Column` / `Widget` |
| Session note field | `range-session-note-field` | `TextField` |
| Save & evaluate button | `range-save-evaluate-session-btn` | `FilledButton` / `ElevatedButton` |
| Session log title | `range-session-log-title` | `Text` |
| This club filter | `range-log-this-club` | `FilterChip` |
| All clubs filter | `range-log-all` | `FilterChip` |
| Session log list | `range-session-log-list` | `RangeSessionLog` |
| Compiled session card | `range-compiled-session-{sessionId}` | `Card` |
| Standalone block tile | `range-session-{drillId}` | `Card` |
| Empty session log | `range-session-empty` | `Text` |

## 8. Swing check (`RNGE-027`)

A videocam button on the Range AppBar opens a full-screen route. The four tabs stay. Save Drill and Save and evaluate stay as they are and do not call the model.

The guide is two picture cards and one line, "Film one or two swings." Privacy, always visible: "This clip is processed in the cloud and not kept."

Reuben drops the drawings in later. Keep these file names:

- Down the line: `assets/images/swing_check_down_the_line.png`
- Face on: `assets/images/swing_check_face_on.png`

Pale placeholders occupy those paths so the build is not blocked. Replace the PNGs in place. The screen shows the file name only when the asset is missing.

| Element | ValueKey | Widget |
| :--- | :--- | :--- |
| Privacy line | `swing-check-privacy` | `Text` |
| Offline | `swing-check-offline` | `Text` |
| Sign in | `swing-check-sign-in` | `ElevatedButton` |
| Opt-in dismiss | `swing-check-opt-in-dismiss` | `OutlinedButton` |
| Opt-in continue | `swing-check-opt-in-continue` | `ElevatedButton` |
| Quota (3 used) | `swing-check-quota` | `Text` |
| Down the line | `swing-check-angle-dtl` | `InkWell` |
| Face on | `swing-check-angle-face` | `InkWell` |
| Link today's session | `swing-check-link-session` | `FilterChip` |
| Choose a clip | `swing-check-pick-video` | `ElevatedButton` |
| Error | `swing-check-error` | `Text` |
| Working status | `swing-check-status` | `Text` |
| Cancel | `swing-check-cancel` | `OutlinedButton` |
| Feel cue | `swing-check-feel-cue` | `Text` |
| Full breakdown | `swing-check-breakdown` | `ExpansionTile` |
| Done | `swing-check-done` | `ElevatedButton` |
