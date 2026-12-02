---
name: golf-ux-friction-audit
description: "Audit My Golf Diary screens for golfer UX friction: tap count, biomechanics overload, rigid forms, and noisy active-round copy. Use before shipping new screens, forms, scorecards, range trackers, or diary views, and when asked to audit a directory, a pull request, or a single screen for friction."
---

# Golf UX friction audit

Score each audited screen for friction and return concrete Flutter refactors that keep basic on-course and range flows effortless.

## When to use

- Before shipping a new or reworked screen, form, scorecard, range tracker, or diary view
- When asked to audit a directory (for example `golf_diary_app/lib/screens/`), a pull request, or one screen
- After adding metrics, coach output, or input fields to an existing flow

Do **not** use this skill for visual theming (see [`docs/context/UI_UX_Design_Guide.md`](../../../docs/context/UI_UX_Design_Guide.md)) or for publishing (use `publish-pwa-github-pages` or `publish-github-release-pwa-apk`).

## Preconditions

1. **Run graphify before reading code.** From the repo root:
   - `graphify query "<screen or flow you are auditing>"` to find the files and symbols
   - `graphify explain "<concept>"` (for example `"progressive disclosure"`, `"scoring format"`)
   - `graphify path "<WidgetA>" "<ServiceB>"` to trace a widget to its repository or sync code
   - Only then use Read or Grep for line-level evidence. After any code change, run `graphify update .`.
2. For a pull request, list the changed files first: `gh pr diff <number> --name-only`, then graphify each touched screen.
3. Skim [`docs/context/Architecture.md`](../../../docs/context/Architecture.md) § Constraints & non-negotiables so refactors stay inside the stack and schema rules.

## Audit map (real paths under `golf_diary_app/lib/`)

| Area | Primary files | What to look at |
| :--- | :--- | :--- |
| Home tabs | `screens/home_shell.dart` | My Bag, Range, On Course, Scorecard destinations |
| On Course FWY / SIM | `screens/fairway_tracker_screen.dart` (FWY/SIM toggle, keys `oncourse-mode-course` / `oncourse-mode-simulator`), `on_course/fwy_aim.dart`, `on_course/on_course_hud_gating.dart`, `on_course/on_course_shot_segment.dart`, `widgets/fwy_hole_map.dart`, `widgets/fwy_overlays.dart`, `widgets/oncourse_map_pane.dart` | Taps per shot, HUD density, overlay copy |
| Caddy on course | `screens/caddy_on_course_screen.dart`, `screens/caddy_scorecard_screen.dart` | Same capture ceiling for the paired caddy |
| Scorecard formats | `screens/scorecard_screen.dart`, `screens/scorecard_hole_editor.dart` (`_HoleEditorSheet`, `_CounterRow`), `widgets/scorecard_cart_panel.dart`, `widgets/round_finish_dialogs.dart`, `models/scoring_format.dart` (Gross, Molave, System 36) | Taps per hole, keyboard entry, finish-round forms |
| Range drills | `screens/range_drill_screen.dart`, `widgets/practice_drill_sheet.dart`, `widgets/range_session_log.dart`, `range/range_drill_clubs.dart`, `data/practice_drill_seed.dart` | Metrics and swing-mechanics inputs on first viewport |
| My Bag stat tiles | `screens/clubs_screen.dart` (`_ClubBagCard`, `_StatTile`, `EditClubDialog`, `SwingNotesDialog`), `services/attest_stroke_stats.dart` | Number of stats per tile, edit-form fields |
| Density settings | `models/golfer_profile.dart` (`YardageDisplayMode`, `YardageUiDensity`), `screens/golfer_profile_settings_screen.dart`, `ui/yardage_display_copy.dart` | Existing hooks for progressive disclosure; reuse them |
| Swing Diary thread | `widgets/diary_launcher.dart` (`DiaryEntryButton`, `Icons.auto_stories_outlined` book icon), `widgets/swing_diary_sheet.dart`, `services/swing_diary_service.dart` | Free-text capture vs. forced fields |
| Coach / Vertex AI | `services/swing_diary_prompt.dart` (`CoachPersona`), `services/coach_persona_store.dart`, `services/vertex_diary_model.dart`, `services/diary_model.dart` | Async extraction, how much coach output reaches active play |
| Persistence (do not break) | `services/local_database_service.dart` (SQLite), `services/cloud_sync_service.dart`, `services/diary_remote.dart` (Firestore) | Schema and sync contracts |

## 1. Context and product persona

Everyday golfers want effortless tracking and natural improvement, not spreadsheet data entry between shots. They open the app with a club in one hand and a group waiting behind them.

Deep biomechanics are the app's superpower: 3:1 tour tempo, Korean swing layers, Harrington pelvic depth, and Vertex AI caddie diagnostics from the coach personas. They must sit behind **progressive disclosure** and never block a basic on-course or range flow. A golfer who ignores every advanced feature should still log a round and a range session quickly and leave feeling good about it.

## 2. The 4-point checklist

Apply every rule to every audited screen, widget, and repository.

### Rule 1: the 3-tap on-course capture ceiling

- Flag any FWY or SIM on-course flow, or any scorecard flow (Gross, Molave, System 36), that needs **more than 3 taps** or **any keyboard typing** to log a shot or a hole.
- Count from the moment the golfer is on the hole view to the moment the shot or hole is saved. Include dialogs, confirmations, and format-specific extra fields (Molave points, System 36 adjustments).
- Recommend: passive defaults (par as the starting score, last club as the default club), smart presets (one-tap +1 / par / bogey chips), deriving format points from strokes instead of asking for them, and watch-sync hooks for hands-free capture.

### Rule 2: progressive disclosure of biomechanics

- In Range drills, My Bag stat tiles, and telemetry views, flag **more than 3 technical metrics** or swing-mechanics inputs on the primary viewport.
- Require moving the rest into an expandable drawer (`ExpansionTile`), a bottom sheet (`showModalBottomSheet`), or an optional **"Coach / Deep Dive"** toggle.
- Prefer wiring the toggle to the existing `YardageDisplayMode` / `YardageUiDensity` profile settings over inventing a new preference.

### Rule 3: conversational capture over rigid forms

- In the Swing Diary thread and session logs, golfers dump one sentence of voice or text; Vertex AI extracts tags and drills asynchronously.
- Flag any flow that forces multi-field dropdowns, required pickers, or several `TextFormField`s after a round or session.
- Recommend a single free-text (or dictation) field, saved immediately, with tags and drills filled in later by `VertexDiaryModel` and shown as editable chips.

### Rule 4: mental quietude guardrail

- Flag pre-shot or active-round copy that reads like a biomechanics lecture, or that shows several swing-thought warnings at once.
- During active play, show **at most one** simple feel or tempo cue (for example "Smooth 3:1"). Full coach diagnostics belong after the hole or after the round.

## 3. Required output

For each audited screen return, in order:

1. **Friction Score** from 1 to 10 (1 = effortless, 10 = "overanalyzing homework"), with a one-line reason.
2. **Offenders**: specific widgets with `file:line` references, such as excess `TextFormField`s, crowded stat tiles, uncollapsed diagnostic panels, multi-step finish dialogs, and long active-round copy. Tag each with the rule it breaks.
3. **Refactoring plan**: concrete Flutter changes that simplify the default view and tuck advanced metrics into progressive disclosure. Every step must keep the SQLite tables and Firestore documents unchanged; change presentation and defaults, not stored fields. If a schema change seems unavoidable, call it out separately for Watson (Architecture) instead of proposing it inline.
4. **Test impact**: existing `Key`s the change touches (check `golf_diary_app/test/`, for example `mgdv_203_progressive_disclosure_test.dart`) and any new `Key`s Eunice should add to the wireframes.

### Output template

```markdown
## Friction audit: <screen name>

**Friction Score:** <1-10> — <one-line reason>
**Files:** `golf_diary_app/lib/<path>.dart`

| Rule | Offender | Location | Note |
| :--- | :--- | :--- | :--- |
| 1 | Hole entry needs typing | `screens/scorecard_hole_editor.dart:<line>` | <taps counted> |
| 2 | 6 metrics on `_StatTile` | `screens/clubs_screen.dart:<line>` | <which metrics> |

### Refactoring plan
1. <change> — <widget / file> — schema impact: none
2. <change> — <widget / file> — schema impact: none

### Test impact
- Touched keys: `<key>`
- New keys for wireframes: `<key>`
```

When auditing a directory or pull request, list screens from highest to lowest Friction Score and finish with the top three fixes across all screens.
