# SHARD-CRSE-041: Map pack pipeline (OSM → stylised hole maps)

| Field | Value |
| :--- | :--- |
| **Shard ID** | CRSE-041 |
| **Module** | CRSE — On Course |
| **Story Ref** | CRSE-006, CRSE-009, CRSE-041 |
| **Priority** | Medium |
| **Status** | Completed (pipeline, upload and client). Catalog parser fix is open in [PR 135](https://github.com/ograva/My-Golf-Diary/pull/135) and is **not merged**. OSM tracing and catalog par checks continue as data upkeep, see § Pack status and § Revision-5 spike. |
| **Complexity** | M |
| **Depends On** | CRSE-020 (surveyed tee/green coordinates) |
| **Feeds** | CRSE-022 (narrowed: app-side fetch, cache, version), CRSE-037 (projection), CRSE-039 (aim markers) |

## Description

Produce the hole map packs that the full-screen Fairway map shows, without Google or other licensed satellite imagery. A standalone Python tool in `tools/map_pack/` (outside the Flutter app) fetches OpenStreetMap golf features through Overpass and normalises each hole to the surveyed tee and green. It renders a stylised flat-colour PNG with the **tee at the bottom**, computes suggested aim **markers**, and writes `manifest.json` and `index.json` following the upload contract below. Uploading to Firebase Storage is an owner step after `validate_pack.py`; this shard's revision-5 spike did **not** upload packs and did **not** rebuild the other 15 courses.

**Why not Google imagery:** Google Maps Platform terms forbid storing or caching imagery for later use and forbid creating derivative works from it. Posterising, tracing, or "cleaning" a Static Maps or Earth image is still a derivative of that image. OSM data is ODbL, and our renders are a Produced Work that needs only attribution.

## Pipeline

`tools/map_pack/` is the whole pipeline. `build_pack.py` never uploads.

1. **OSM fetch.** One Overpass query per course bounding box (surveyed tees and greens padded 250 m) for `way`/`relation` with `golf=*`, `natural=water`, `natural=wood`, `landuse=forest`, and `leisure=golf_course`. The client (`overpass.py`) caches responses in `.cache/` and falls back across public mirrors (`maps.vk.com`, `overpass.private.coffee`, `overpass-api.de`) with backoff. Tags used for drawing and matching: `golf=fairway`, `green`, `tee`, `bunker`, `water_hazard`, `lateral_water_hazard`, `rough`, `hole` (the centreline), plus `natural=water` and `natural=wood`.
2. **Normalise per hole.** Surveyed tee and green from `ph_golf_hole_coords.dart` are authoritative. The OSM `golf=hole` line is the centreline when both ends fall within 40 m of those points; otherwise the centreline is straight. The frame is rotated so the tee is at the bottom and the green at the top.
3. **Render.** Flat-colour PNG, 720×1280, no imagery. Missing green, tee, or (par 4/5) fairway is generated (14 m green circle, tee box, 16 m fairway corridor along the centreline) and listed in `generated`. `coverage` is `osm`, `partial`, or `generated`.
4. **Markers.** One or two strategy markers per hole; see § Marker algorithm. Written to each hole's `markers[]`.
5. **Manifest and index.** `out/<courseId>/manifest.json`, `out/<courseId>/hole_<n>.png`, and `out/index.json`. `--preview-dir` also writes annotated review images (tee, pin, markers, attribution). Previews are not part of the pack.
6. **Validate.** `python validate_pack.py <courseId>` checks the pack against the upload contract (exit 1 on failure).
7. **Upload (owner).** Follow § Upload contract. A version folder is never rewritten.

### Catalog parser (pipeline work; PR 135 not merged)

`courses.py` reads hole pars from `ph_golf_catalog.dart` so packs match what the app ships. On `staging` the matcher is `name: '…'.*?holePars: […]`. A course with no published `holePars` (Cebu Country Club, Veterans Golf Club) steals the **next** course's card; the span guard then drops the match, so those two courses load with no catalog pars. Markers then use length-based par. Cebu hole 7 is catalog par 5 at 459 yds; length-based par 4 would skip the layup.

The fix, on branch `cursor/fwy-map-spike-7a96` ([PR 135](https://github.com/ograva/My-Golf-Diary/pull/135), **open, do not treat as merged**), reads `holePars` from each `PhGolfCourse(...)` block. After that change, every surveyed course loads catalog pars. The revision-5 spike was rebuilt on that branch. Landing the parser fix is part of this pipeline, not a separate data shard.

## Acceptance Criteria

- [x] `python courses.py` lists every course in `ph_golf_hole_coords.dart` with its `courseId` (established `ph-crse-*` from `PH_Golf_Venues.md`, else `ph-crse-<name-slug>`), hole count, and par.
- [ ] After the parser fix lands, `python courses.py` also loads catalog pars for `ph-crse-cebu-cc` and `ph-crse-veterans`. Until [PR 135](https://github.com/ograva/My-Golf-Diary/pull/135) merges, `staging` still uses the spanning `holePars` regex.
- [x] `python coverage.py` prints per-course OSM counts (fairway, green, tee, bunker, water_hazard, hole, water, wood) and how many surveyed holes match an OSM green, fairway, and hole line. The script grades **Good / Partial / Sparse**; the 23 Dec 2026 coverage report names the same bars **well mapped / partial / sparse** (greens matched ≥ 80% and fairways matched ≥ 60%; else greens ≥ 40% or hole lines ≥ 50%; else sparse).
- [x] `python build_pack.py <courseId> [--version N] [--preview-dir DIR]` writes `out/<courseId>/hole_<n>.png` (720×1280, tee at the bottom), `out/<courseId>/manifest.json`, and updates `out/index.json`. Previews are annotated and not part of the pack.
- [x] Catalog pars that contradict the surveyed length are flagged (`parWarning`), and markers use the length-based par.
- [x] Missing green, tee, or (par 4/5) fairway is generated, and the hole lists it in `generated` with `coverage` = `partial` or `generated`.
- [x] Markers: par 4 → one `target`; par 5 → `target` plus `layup`; par 3 → none. Each has `id`, `kind`, `lat`, `lon`, and `reason`.
- [x] `python validate_pack.py <courseId>` checks a pack against the contract (exit code 1 on failure). Manifest `attribution` must credit OpenStreetMap contributors.
- [x] Spike (revision 5): run on Club Intramuros (`ph-crse-club-intramuros`, well mapped) and Cebu Country Club (`ph-crse-cebu-cc`, weakest partial; no course rated sparse). Both packs pass `validate_pack.py`. Previews reviewed. Packs were **not** uploaded. The other 15 courses were **not** rebuilt.
- [x] Owner uploads the first pilot packs following the contract; the CRSE-022 client reads them on device and on the PWA. All 17 courses are live at `v1` (checked 2026-12-12 with an anonymous app token: every manifest and hole image readable, unauthenticated reads refused).
- [ ] Missing OSM features on pilot courses are traced **in OpenStreetMap** (Bing or Esri imagery only), and the packs are rebuilt. Ongoing data upkeep, not a code task: see § Pack status.

## Test coverage

- [x] **Pipeline (Python, not Flutter):** `python courses.py`; `python coverage.py`; `python build_pack.py` on the two spike courses; `python validate_pack.py` for those packs. No `flutter test` for the tool itself.
- [x] **App client:** CRSE-036 / CRSE-022 tests cover pack image, `oncourse-map-attribution`, marker snap, and vector / stand-in fallback. Keys: `oncourse-map-background`, `oncourse-map-pack-image`, `oncourse-map-attribution`, `oncourse-map-download`, `oncourse-map-marker-{id}`.
- [ ] **Parser fix:** after PR 135, re-run `python courses.py` and confirm Cebu and Veterans print catalog pars.

## Course IDs (`ph-crse-*`)

`courseId` is the established ID from `docs/context/PH_Golf_Venues.md` when one exists. Otherwise `ph-crse-` + the canonical name lower-cased, with non-alphanumeric runs turned into `-`. **All 17** courses in the 23 Dec 2026 coverage check already have established IDs, so the name-based fallback is unused for that set. The app maps the canonical name through `kCourseMapPackIds`.

Hallow Ridge is surveyed for 9 holes (venues list 18). Sherwood Hills is surveyed for 13 holes (venues list 18). Ratings use the surveyed hole count.

| Course | courseId | ID source |
| :--- | :--- | :--- |
| Wack Wack Golf & Country Club — East | `ph-crse-wack-wack-east` | venues |
| Wack Wack Golf & Country Club — West | `ph-crse-wack-wack-west` | venues |
| Manila Golf and Country Club | `ph-crse-manila-golf` | venues |
| Villamor Golf Club | `ph-crse-villamor` | venues |
| Club Intramuros Golf Course | `ph-crse-club-intramuros` | venues |
| Camp Aguinaldo Golf Club | `ph-crse-camp-aguinaldo` | venues |
| Veterans Golf Club | `ph-crse-veterans` | venues |
| Philippine Navy Golf Club | `ph-crse-phil-navy` | venues |
| Manila Southwoods — Masters Course | `ph-crse-southwoods-masters` | venues |
| Manila Southwoods — Legends Course | `ph-crse-southwoods-legends` | venues |
| Valley Golf & Country Club — South | `ph-crse-valley-south` | venues |
| Valley Golf & Country Club — North | `ph-crse-valley-north` | venues |
| Eagle Ridge G&CC — Nick Faldo Course | `ph-crse-eagle-ridge-faldo` | venues |
| Ayala Greenfield Golf & Leisure Club | `ph-crse-ayala-greenfield` | venues |
| Cebu Country Club | `ph-crse-cebu-cc` | venues |
| Hallow Ridge Filipinas Golf (KC Filipinas) | `ph-crse-hallow-ridge` | venues |
| Sherwood Hills Golf Club | `ph-crse-sherwood-hills` | venues |

Later surveyed layouts with packs: `ph-crse-alabang-cc`, `ph-crse-beverly-place`, `ph-crse-lakewood`. Those three sit outside the 17-course coverage check.

## ODbL attribution

- Source: OpenStreetMap only. Licence: **ODbL 1.0**.
- Rendered PNGs are a **Produced Work**. Show **"© OpenStreetMap contributors"** wherever a pack image is visible (`oncourse-map-attribution`).
- Manifest `attribution` is `© OpenStreetMap contributors (ODbL)` (`tools/map_pack/render.py`).
- Marker coordinates in the manifest are derived OSM database content. If the manifests are published, offer them under ODbL.
- Gap-filling traces belong **in OpenStreetMap**, using Bing or Esri World Imagery. **Never trace from Google.** Until a gap is fixed, the pipeline draws generated shapes and flags the hole `partial` or `generated`.

## OSM coverage (Overpass, 23 Dec 2026, 5:59–6:04 PM PHT)

**12 well mapped, 5 partial, 0 sparse.** Every course has `golf=hole` lines on every surveyed hole. Partial: Wack Wack East, Wack Wack West, Valley South (8/14 fairways = 57%), Ayala Greenfield (2/13 fairways; greens 18/18), Cebu Country Club (11/18 greens, 4/14 fairways). `golf=rough` is absent on 12 of 17; that does not by itself drop a course out of well mapped.

## Revision-5 spike (23 Dec 2026, about 6:07 PM PHT)

Two-course run of `tools/map_pack/build_pack.py` on branch `cursor/fwy-map-spike-7a96` (parser fix included). OSM base timestamps: Intramuros `2026-12-23T10:03:51Z` (6:03 PM PHT), Cebu `2026-12-23T10:04:50Z` (6:04 PM PHT). Both packs pass `validate_pack.py`. **Nothing was uploaded. The other 15 courses were not rebuilt.**

| Course | ID | Why | OSM / partial / generated | Markers |
| :--- | :--- | :--- | :---: | ---: |
| Club Intramuros Golf Course | `ph-crse-club-intramuros` | Well mapped | 18 / 0 / 0 | 11 |
| Cebu Country Club | `ph-crse-cebu-cc` | Weakest of the 17; sparse stand-in | 5 / 7 / 6 | 18 |

Every hole used the surveyed tee and green as endpoints, rotated tee-bottom. All 36 holes matched an OSM `golf=hole` centreline.

**Intramuros.** All 18 holes drew OSM greens, tees, fairways, bunkers, water, and woods. Hole 7 (par 5) got a `target` and a `layup`. Par 3s got no markers. Hole 14 is catalog par 4 at 211 yds tee-to-green, so `parWarning` fired and markers used length-based par 3 (no marker). No generated features.

**Cebu.** Holes 1, 3, 4, 5, 6 rendered from OSM core features. Par 5s 2, 7, 11, 16 got `target` plus `layup` (hole 7 needs the catalog parser fix). Partial (7): 2 tee; 7, 8, 11, 16 tee+fairway; 10 green+fairway; 18 fairway. Generated (6): 9, 12, 14, 17 green+tee+fairway; 13, 15 green+tee.

Preview PNGs live in the Project store under `media/fwy-map-spike/` (contact sheets plus one PNG per hole). They are review artefacts, not Storage objects.

## Pack status (live `v1`, 2026-12-12)

All 17 surveyed courses: 305 holes, no missing images, attribution present. The revision-5 spike did not replace these live packs.

**Uploaded `v1`** (2026-12-15). Tee and green coordinates are in the app, and the packs are in the bucket:

| Course | OSM / partial / generated holes |
| :--- | :--- |
| `ph-crse-beverly-place` | 18 / 0 / 0 |
| `ph-crse-lakewood` | 18 / 0 / 0 |
| `ph-crse-alabang-cc` | 2 / 12 / 4 |

**Needs OSM tracing** (holes drawn with generated shapes; rebuild as `--version 2` after tracing, and only after the spike look is accepted):

| Course | OSM / partial / generated holes | Generated parts |
| :--- | :--- | :--- |
| `ph-crse-wack-wack-west` | 2 / 16 / 0 | fairway 14, tee 11 |
| `ph-crse-cebu-cc` | 5 / 7 / 6 | tee 11, fairway 10, green 7 |
| `ph-crse-ayala-greenfield` | 7 / 6 / 5 | fairway 10, tee 6, green 5 |
| `ph-crse-wack-wack-east` | 7 / 11 / 0 | fairway 10, tee 2 |

Minor: Southwoods Legends (2 fairways), Villamor (2 tees), Camp Aguinaldo, Valley South (1 fairway each), Phil Navy (1 green). The other 6 courses are fully OSM.

**Catalog par contradicts surveyed length** (`parWarning`; the app scores with the catalog par). Owner to check on site or against the official scorecard whether the par or the tee/green coordinates are wrong (`PH_Golf_Venues.md` / `PH_Golf_Course_Hole_Coordinates.md`):

| Course | Holes |
| :--- | :--- |
| `ph-crse-sherwood-hills` | 2 (par 3, 472 yds), 8 (par 5, 327), 15 (par 5, 284), 16 (par 3, 391), 17 (par 4, 140), 18 (par 4, 180) |
| `ph-crse-villamor` | 3 (par 3, 363), 4 (par 5, 190), 12 (par 4, 172), 13 (par 3, 511) |
| `ph-crse-eagle-ridge-faldo` | 4 (par 5, 360), 18 (par 4, 180) |
| `ph-crse-camp-aguinaldo` | 7 (par 4, 187) |
| `ph-crse-club-intramuros` | 14 (par 4, 211) |

The Sherwood Hills and Villamor patterns (a par 3 over 450 yds next to a short par 5) look like swapped hole coordinates rather than wrong pars.

## Upload contract (owner's upload; read-only for the app)

Do not upload a pack that fails `python tools/map_pack/validate_pack.py <courseId>`. The revision-5 spike stopped at local `out/` and previews.

### Paths (default Firebase Storage bucket)

```
course_maps/index.json                                   # Cache-Control: no-cache
course_maps/{courseId}/v{version}/manifest.json          # Cache-Control: public, max-age=31536000, immutable
course_maps/{courseId}/v{version}/hole_{n}.png           # or .webp; name must match imagePath; immutable
```

Upload exactly what `build_pack.py` writes under `out/`. Upload images first, then `manifest.json`, then `index.json` last, so a client never sees a version whose files are missing. A version's folder is never rewritten; a change ships as a new `v{version}` folder and an `index.json` bump. The pre-versioning layout (`course_maps/{courseId}/manifest.json`, `hole_{n}.png`) is still read as a fallback and kept for older builds; `upload_packs.py --migrate-legacy` copies it into `v{version}/`.

`upload_packs.py` validates every pack, uploads images, then each `manifest.json` to `course_maps/<courseId>/v<version>/`, then `course_maps/index.json` last (merged with the versions already in the bucket). Target bucket: `novusinc-8df79.appspot.com`. Admin credentials only (`GOOGLE_APPLICATION_CREDENTIALS` or `FIREBASE_SERVICE_ACCOUNT_JSON`).

### `courseId`

The established ID from `docs/context/PH_Golf_Venues.md` when one exists (all 17 surveyed courses in the coverage check have one, for example `ph-crse-club-intramuros`). Otherwise `ph-crse-` + the course name lower-cased, with non-alphanumeric runs turned into `-`. See § Course IDs. The app must map the canonical course name to this ID.

### `index.json`

```json
{ "schema": 1, "courses": [ { "courseId": "ph-crse-villamor", "version": 2 } ] }
```

The app fetches this once per online session and downloads a pack again only when the remote `version` differs from the stored one. Bump `version` (`--version N`) on **any** change to images, markers, or the manifest.

### `manifest.json`

| Field | Type | Notes |
| :--- | :--- | :--- |
| `schema` | int | `1` |
| `courseId`, `courseName` | string | `courseId` must equal the folder name |
| `version` | int | Matches `index.json` |
| `source` | string | `openstreetmap` |
| `attribution` | string | Shown on the map whenever a pack image is visible: `© OpenStreetMap contributors (ODbL)` |
| `license` | string | Informational |
| `holes[]` | array | One entry per surveyed hole |
| `holes[].holeNumber`, `par`, `lengthYds` | int | `lengthYds` along the centreline |
| `holes[].parSource` | string | `catalog`, `estimated` (no catalog par), or `length` (catalog par contradicts the surveyed length) |
| `holes[].markerPar` | int | Par the markers were computed for |
| `holes[].parWarning` | string \| null | Set when the catalog par contradicts the surveyed length; the app keeps scoring with `par` |
| `holes[].imagePath`, `widthPx`, `heightPx` | | 720×1280 portrait; **pre-rotated, tee at the bottom** |
| `holes[].frame` | object | `centerLat`, `centerLon` (image centre), `bearingDeg` (compass bearing of tee→green, which is "up" in the image), `metersPerPixel` |
| `holes[].corners` | object | `topLeft`, `topRight`, `bottomLeft`, `bottomRight` → `{lat, lon}`: the exact image corners |
| `holes[].bbox` | object | Axis-aligned bounds of the corners, for older clients only; **do not use it to project a rotated image** |
| `holes[].tee`, `holes[].green` | `{lat, lon}` | Surveyed points (same as the app catalog) |
| `holes[].centerlineSource` | string | `osm` or `straight` |
| `holes[].coverage` | string | `osm`, `partial`, or `generated` |
| `holes[].generated` | string[] | Any of `green`, `tee`, `fairway` drawn without OSM data |
| `holes[].markers[]` | array | `{id, kind: "target"\|"layup", lat, lon, reason}`; empty for par 3. `id` is `{courseId}-h{n}-target` or `{courseId}-h{n}-layup` |

Images: 720×1280 portrait, **pre-rotated with the tee at the bottom**, flat-colour OSM renders. No Google or other licensed imagery, and no derivatives of Google imagery. `validate_pack.py` also rejects a hole image over 600 000 bytes.

**Projection for the app (CRSE-037):** for a point at local metres east/north of `frame.center`, rotate by `bearingDeg` so that tee→green points up, then divide by `metersPerPixel` and offset from the image centre. `corners` lets the app check its maths. The app never rotates pack images; it only rotates its own vector and stand-in drawings.

### Storage access (owner)

- Rules: `match /course_maps/{path=**} { allow read: if request.auth != null; allow write: if false; }` (`storage.rules`). Uploads use admin credentials (`gsutil`, `upload_packs.py`, or the console), never the app.
- Bucket CORS (`storage.cors.json`) for the PWA origins (GitHub Pages and `http://localhost:*`), `GET` only.
- No API keys for any map provider are needed or allowed.
- Check before upload: `python tools/map_pack/validate_pack.py <courseId>`.

## Marker algorithm

One or two strategy markers per hole. Input: the hole's centreline, fairway polygon, and hazard polygons (bunker, water, wood) from the OSM fetch, plus the surveyed tee and green.

1. **Band:** tee shot 190–240 yds from the tee, capped to leave at least 50 yds. Par-5 second shot: 150–200 yds from the first marker.
2. **Candidates:** a forward arc of ±35° around the ball-to-green direction, in 4 m radial steps and 2° angular steps. A candidate is kept only within 30 m of the centreline or inside a fairway polygon.
3. **Score (lower is better):** yards left to the green (tee target), or |yards left − 100| for the par-5 layup; plus 1 point per metre from the centreline; plus hazard penalties inside buffers (water and water hazards 15 m → +400, bunkers 8 m → +150, wood 5 m → +80); minus 60 inside a fairway.
4. **Output:** the best candidate per shot, with a `reason` (for example "214 yds carry, leaves 166 yds, in fairway, 23 yds clear of hazards"). Holes with no fairway or hazard data say so in `reason`. Par 3 → none; par 4 → one `target`; par 5 → `target` plus `layup`.

An admin site to review and override markers comes later. For now, the pipeline outputs JSON plus preview images for manual review.

## Dev notes

- Inputs come from the app's Dart sources (`ph_golf_hole_coords.dart`, `ph_golf_catalog.dart`) and `PH_Golf_Venues.md`, so packs match what the app ships.
- Land the catalog parser fix ([PR 135](https://github.com/ograva/My-Golf-Diary/pull/135)) before rebuilding Cebu or Veterans for upload. That PR is not merged.
- Overpass: the public mirrors are rate-limited. The client caches responses in `.cache/` and falls back across mirrors with backoff, at one query per course.
- ODbL: rendered PNGs are a Produced Work (attribution required). The manifest's marker coordinates are derived from OSM data; if the manifests are published, offer them under ODbL.
- Fix gaps upstream in OSM (Bing or Esri tracing only), then rebuild. Never trace Google.
- Do not scale a rebuild to all 17 courses, and do not upload, until the revision-5 spike look is accepted.
- See the Agent Store plan `docs/fwy-map-layout-plan.md` (revision 5) for the full FWY design. Commands: `tools/map_pack/README.md`.
