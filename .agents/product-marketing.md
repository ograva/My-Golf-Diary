# Product Marketing Context — My Golf Diary

**Document version:** v1 (draft for review)
**Last updated:** 2026-12-11

> Drafted from the `ograva/My-Golf-Diary` repo: README, ProjectBrief, PRD 1.13, Roadmap-V3 and the shipped app. Lines marked **[confirm]** were inferred from the repo, not stated by the founder. Lines marked **[gap]** need real data.

## Product Overview

**One-liner:** The golf diary that follows you from your first bucket of balls to your first tournament.

**What it does:** My Golf Diary keeps one record of your whole golf life on your phone: how far each club really goes, what you worked on at the range, every shot and score on the course, and your rounds in Philippine tournament formats. Practice updates the same club numbers you read on the course. An AI coach reads that diary and answers when you ask. It works with no signal and needs no account to start.

**Product category:** Golf app / golf GPS and scorecard app (the shelf golfers search). Our wider claim is the **golf diary**, a personal record and practice companion, not just a GPS app. **[confirm which shelf to lead with in store listings]**

**Product type:** Consumer mobile app (Flutter, Android/iOS) plus a web app (PWA). Local-first, with optional cloud sync.

**Business model:** Free today. Roadmap direction: free capture forever; a **Pro** tier unlocks analytics on all past rounds, priced near NGAP's ₱500/year, paid one-time or yearly via GCash, Maya or the app stores. **[confirm: pricing and what stays free are still open questions in Roadmap-V3 §7]**

## Target Audience

**Primary market:** Amateur golfers in the Philippines, starting in Metro Manila (Club Intramuros pilot). Expand to other PH courses and sim venues, then beyond.

**Who it's for:** The individual golfer who wants to get better and keep a record of it, from beginner to seasoned amateur. The app adapts copy and detail to skill tier (beginner / amateur / seasoned).

**Primary use case:** Know your real distances and keep an honest record of your game, so practice and play build on each other.

**Jobs to be done:**
- "Tell me which club to pull." Trusted yardages per club, from my own range and course shots.
- "Help me practise with a purpose." Drills, range blocks and a coach that sees what I did on the course.
- "Keep my score honestly, the way we actually play here." Mulligans, concedes, penalties, Molave Points, System 36, caddie-attested cards.

**Use cases across the golfer journey:**
- **Learn your clubs:** onboarding wizard, starter bag, Shortest · Usual · Best yardages per club, swing notes.
- **Train at the range or sim bay:** drill catalog, putting and approach drills, block min/max/avg, session log, swing check video.
- **Play the course:** FWY mode with hole map, live yards to pin and shot tracing; SIM mode for simulator rounds.
- **Keep the score:** 9/18 scorecard, cart view for bright sun, caddie QR pairing, flight cards.
- **Compete:** Philippine formats (Molave Points, System 36, paid mulligans), attested scorecard PDF; tournament enrollment next.
- **Reflect:** one diary thread that logs every session and round, with an AI coach on request.

## Personas

B2C, so these are user personas, not buying committees. From the ProjectBrief, plus the founder's journey framing.

| Persona | Cares about | Challenge | Value we promise |
|---------|-------------|-----------|------------------|
| **Bag-first Blake** (learning the clubs) | Knowing what each club does before a round | Mixed or new bag; numbers live in memory | Your bag, with your real Shortest · Usual · Best for every club |
| **Range-first Riley** (practises weekly at a range or sim) | Drill blocks, tempo, getting better between rounds | Range numbers never reach the course | One save updates the same club card you read on the course |
| **Rounds-first Rory** (plays courses) | A card that matches real play; quick logging between swings | Phone is slow or awkward at the cart | Record the shot at the ball, finish the hole, the card fills itself |
| **Tournament-bound golfer** **[confirm as a persona]** | Club, corporate and charity events in local formats | Paper cards, format math, disputes | Molave, System 36 and attested scores from the same diary |

## Problems & Pain Points

**Core problem:** A golfer's game is scattered across memory, the caddie's paper card, range sessions that leave no trace, and apps that don't talk to each other. Club distances drift, practice doesn't connect to the course, and the round gets rebuilt from memory afterwards.

**Why alternatives fall short:**
- GPS and score apps (e.g. TheGrint) track the round but not the range. Club averages come only from on-course shots.
- Range and sim sessions produce numbers that are never written down or never reach the bag.
- Paper cards and Viber chats hold the score but not the story of the round.
- Generic apps ignore how golf is played here: caddies, mulligans, Molave Points, System 36.

**What it costs them:** Confidence at address, strokes from the wrong club, practice time spent on the wrong thing, and no record of progress.

**Emotional tension:** "Am I actually getting better?" Doubt over club choice. Embarrassment over a messy card in a tournament. **[gap: validate with interviews]**

## Competitive Landscape

**Direct:** **TheGrint** — strong at GPS, handicap, stats and group games, with 40,000+ courses. Falls short because it has no range drills, no sim logging, no practice diary, and no PH formats or mulligan handling.
**Direct (to research):** Other GPS/score apps PH golfers use. **[gap: list them]**
**Secondary:** **Gscore** (club tournament scoring, B2B) — runs the event, not the golfer's own record. **NGAP WHS** — the official handicap; we complement it and never compete.
**Indirect:** Caddie plus paper card; Viber/KaGolf group chats; notes apps; Garmin/Huawei watches and lasers — each holds one piece, none keep the whole journey.

## Differentiation

**Key differentiators:**
- **The whole journey in one diary:** clubs → range → course → scorecard → tournament, feeding each other.
- **Range-to-bag loop:** range and sim blocks update your club yardages (TheGrint can't).
- **Built for Philippine golf:** caddie pairing, mulligans tracked separately, Molave Points, System 36, surveyed PH courses.
- **AI coach that knows your diary:** it reads your practice and rounds, and answers when you ask.
- **Works offline, no account to start:** a full round works with no signal.

**How we do it differently:** We start from the golfer's own record (a diary), not from a course database or a leaderboard.

**Why that's better:** Practice and play stop being separate, so improvement shows up in your own numbers.

**Why customers choose us:** **[gap: ask early users]**

## Objections

| Objection | Response |
|-----------|----------|
| "I already use TheGrint / another GPS app." | Keep it for handicap if you like. My Golf Diary covers what it doesn't: the range, the sim bay, and your real club numbers. **[confirm tone]** |
| "Logging every shot ruins my round." | Log only at the ball, between swings. Or skip shots and keep the scorecard only. |
| "My caddie already keeps score." | Pair your caddie by QR and the card is shared and attested. |
| "Is my course mapped?" | Surveyed PH holes get a map and live yards; other holes still log shots and scores. **[confirm wording]** |
| "Another subscription?" | Capture stays free. **[confirm pricing]** |

**Anti-persona:** Golfers who want an official handicap service, a social feed first, or launch-monitor automation; club operators looking for tournament-management software. **[confirm]**

## Switching Dynamics

**Push:** Range numbers vanish; app distances feel wrong; the card has to be rebuilt after the round; nothing fits local formats.
**Pull:** One diary for the whole game, a coach that knows it, offline use, built for PH courses and caddies.
**Habit:** Caddie and paper card; group chats; an existing app with past rounds in it.
**Anxiety:** Losing data; battery drain on a 5-hour round; fiddling with the phone mid-round; privacy.

## Customer Language

**How they describe the problem:** **[gap: no verbatim quotes yet — collect from beta users and PH golf Viber groups]**
**How they describe us:** **[gap]**
**Words to use:** diary, your bag, carry, usual / best, range, bucket, sim, flight, barkada, caddie, Molave, System 36, mulligan, gimme
**Words to avoid:** telemetry, data platform, "official handicap" (we are not NGAP), jargon like dispersion or strokes-gained with beginners
**Glossary:**

| Term | Meaning |
|------|---------|
| FWY / SIM | On Course modes: real fairway with GPS, or simulator bay with typed yards |
| Usual | The club's average carry (Avg in full mode) |
| Diary | The single thread of notes, auto-entries and coach replies |
| Flight | A shared card for up to four players |
| Attest | Caddie or marker confirms the scorecard |
| Molave Points / System 36 | Philippine scoring formats |

## Brand Values

Proposed from what the app already does and refuses. **[confirm each, and the costs]**

**1. Your diary works without us.** Everything works on your phone, offline, with no account.
*Costs us:* Slower growth signals; sign-in and cross-device sync come later and are harder to build. **[confirm]**

**2. The coach waits to be asked.** Range blocks and rounds are logged without calling the AI; it answers only when you write to it.
*Costs us:* Fewer "magic" moments pushed at the user. **[confirm]**

**3. We keep your score honest, the way you play.** Mulligans, concedes and penalties are recorded, not hidden; flight edits are stamped.
*Costs us:* We can't flatter scores. **[confirm]**

**4. We complement the caddie and NGAP.** No green-reading maps, no official handicap claims.
*Costs us:* Features competitors sell. **[confirm]**

**5. Golf first, phone second.** Few taps, GPS only on tap, big type in the sun.
*Costs us:* No continuous tracking or auto-detected shots. **[confirm]**

**Where each one is enforced:**
1. SQLite local store; sync optional (README, Architecture §Constraints).
2. PRD RNGE-004: triggered entries never call the model.
3. MGDV-601 scoring; Roadmap V3-GAME-03 edit stamps.
4. Roadmap-V3 §5.3 "Deliberately not picked"; V3-HCP-01 "never claims to be official".
5. Roadmap-V3 §5.3 (no continuous GPS); MGDV-401 cart view.

## Brand Voice

| Attribute | Means | Doesn't mean | Example line (from README) |
|-----------|-------|--------------|--------------|
| Plain | Short sentences, everyday words | Dumbed down | "Look up a club before you pull it." |
| Direct | Second person, tells you what to do | Bossy | "Play the hole from one screen." |
| Golfer-to-golfer | Uses the words used at the course | Inside jokes | "Tap **Hit** as you go through the pile." |
| Calm | Reassuring about data and signal | Salesy | "You do not need an account." |

**Tone by context:**
- Support: patient, step by step.
- Launch: proud but concrete; show the journey.
- Errors: say what happened and what is saved ("Your round is safe on this phone").
- Sales/store: lead with the outcome, then the proof.
- Social: Taglish OK for PH audiences; barkada humour; share-card visuals. **[confirm]**

**Terms we own:** golf diary, the journey (clubs → range → course → tournament), Shortest · Usual · Best
**Never use (and why):** "official handicap" (NGAP's), "platform" (sounds like software for clubs), hype words like "revolutionary"

## Proof Points

**Metrics:** **[gap: no usage data yet]**
**Customers:** Pilot at Club Intramuros Golf Course. **[confirm status]**
**Testimonials:** **[gap]**
**Value themes:**

| Theme | Proof |
|-------|-------|
| Whole journey in one app | Shipped: bag, range, swing check, FWY/SIM, scorecard, caddie pairing, flights, attested PDF |
| Built for PH golf | Surveyed PH courses, Molave / System 36, mulligan tracking |
| Works anywhere | Offline-first; Android, iOS and web |

## Goals

**Business goal (stated by founder):** Make the app indispensable to each individual golfer first, then grow a large following that can support community and golf-circle features later.
**Sequence:** Individual value (V2 completion + V3 wave 1–2) → flight and barkada games (wave 3) → community / golf circles.
**Conversion action:** Install → finish onboarding → log a first range block or round. **[confirm]**
**North-star candidates:** Weekly active diarists; % of users with both range and course entries; rounds logged per month. **[confirm]**
**Current metrics:** **[gap: analytics not yet in the app]**

## Learnings
*Decisions and tested lessons. Newest first. Keep it to about 20 active entries.*

| Date | Learning | Evidence | Applies to | Status |
|------|----------|----------|------------|--------|
| 2026-12-11 | Individual golfer first; community features only after a large user base | Founder decision | All | active |

## Changelog
*Newest first.*
- v1 (2026-12-11) — Initial context, drafted from the repo and the founder's journey and community goals.
