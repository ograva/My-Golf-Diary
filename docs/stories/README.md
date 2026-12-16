# Development stories — My Golf Diary

File-per-story product narratives for **Eunice** wireframe coverage and **Poe** sharding. Requirements source of truth remains [PRD §3](../context/PRD.md); engineering detail may live in [shards](../shards/) — stories do not duplicate full shard AC.

**Validation:** [PRD ↔ Architecture](../context/PRD-Architecture-validation.md) (2026-11-20).

## Index by prefix

| Prefix | Folder | Count | Focus |
| :--- | :--- | ---: | :--- |
| **BAG** | [BAG/](BAG/) | 4 | My Bag categories, stat tiles, notes |
| **CRSE** | [CRSE/](CRSE/) | 13 | On Course FWY/SIM, map packs, holing stroke |
| **SCOR** | [SCOR/](SCOR/) | 4 | Grid, editor, cart view |
| **RNGE** | [RNGE/](RNGE/) | 6 | Drills, blocks, session log, diary thread, swing check |
| **SYNC** | [SYNC/](SYNC/) | 10 | Auth, sync, avatar menu |
| **MGDV** | [MGDV/](MGDV/) | 24 | Onboarding, disclosure, header actions, cart epic, caddy, MGDV-601 shipped, MGDV-6-010…015 planned, MGDV-8 A1/A2 planned |
| **PWA** | [PWA/](PWA/) | 2 | GitHub Pages publish, offline precache shell |
| **SHELL** | [SHELL/](SHELL/) | 1 | Tab state |

**Total:** 64 story files.

### MGDV-8 Know & fix your game (Roadmap A1 + A2)

| Story | Stage | Priority |
| :--- | :--- | :--- |
| [MGDV-801](MGDV/MGDV-801-round-stats-summary.md) Round stats summary | A1 | High |
| [MGDV-802](MGDV/MGDV-802-scorecard-quick-stats.md) Quick stat entry on the Scorecard | A1 | High |
| [MGDV-803](MGDV/MGDV-803-stats-over-time.md) Stats over time (My game) | A1 | High |
| [MGDV-804](MGDV/MGDV-804-course-vs-range-carry.md) On-course vs Range carry | A1 | Medium |
| [MGDV-805](MGDV/MGDV-805-simulator-rounds-apart.md) Simulator rounds kept apart | A1 | High |
| [MGDV-811](MGDV/MGDV-811-strokes-lost.md) Where I lose strokes | A2 | High |
| [MGDV-812](MGDV/MGDV-812-score-goal.md) Score goal: break 100/90/80 | A2 | High |
| [MGDV-813](MGDV/MGDV-813-drill-suggestions.md) Drill suggestions | A2 | High |
| [MGDV-814](MGDV/MGDV-814-round-review-diary.md) Round review in the diary | A2 | Medium |
| [MGDV-815](MGDV/MGDV-815-pre-round-plan.md) Pre-round plan from my bag | A2 | Low |

### MGDV-6 pilot index

| Story | Status |
| :--- | :--- |
| [MGDV-601](MGDV/MGDV-601-scoring-formats-epic.md) | Shipped |
| [MGDV-6-010 … 015](MGDV/MGDV-6-club-tournament-pilot.md) | Planned (Intramuros pilot) |

## Naming

`[PREFIX]/[PREFIX-###]-[slug].md` — IDs match PRD story IDs where they exist (`BAG-010`, `CRSE-036`, `MGDV-201`, etc.).

## Status legend

| Status | Meaning |
| :--- | :--- |
| **Shipped** | In `golf_diary_app/` today |
| **Partial** | Core shipped; gaps in PRD §7 / Architecture §8 |
| **Planned** | Forward scope, not fully implemented |