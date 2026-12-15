"""Find which Philippine venues without a map pack could get one.

    python discover.py                    # scan: markdown table, + out/discover/scan.json
    python discover.py --json             # scan rows as JSON
    python discover.py --emit ph-crse-x   # tee/green coordinates from OSM hole lines

The scan makes one Overpass query for every `leisure=golf_course` in the
Philippines, with counts of the golf features mapped inside each, and matches
them by name to the `ph-crse-*` venues in PH_Golf_Venues.md that have no
surveyed coordinates yet (courses.py lists the ones that do).

A venue is **Ready** when OSM has a `golf=hole` line with a `ref` for every
hole: tee = first point of the line, green = last point (the same source as
PH_Golf_Course_Hole_Coordinates.md). `--emit` prints a Dart block for
`ph_golf_hole_coords.dart` and a markdown section for the coordinates doc.
Review both before committing: OSM hole lines are volunteer data.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

import overpass
from courses import VENUES_MD, load_courses

OUT_DIR = Path(__file__).resolve().parent / "out" / "discover"

# Centre comes from `out center` on the course itself. Overpass rejects
# lat()/lon() inside `make` ("cannot have an input set").
SCAN_QUERY = """[out:json][timeout:600];
area["ISO3166-1"="PH"][admin_level=2]->.ph;
(
  way["leisure"="golf_course"](area.ph);
  relation["leisure"="golf_course"](area.ph);
)->.courses;
foreach.courses->.c(
  .c out center tags;
  .c map_to_area->.a;
  way["golf"="hole"](area.a)->.h;
  way["golf"="green"](area.a)->.g;
  way["golf"="fairway"](area.a)->.f;
  way["golf"="tee"](area.a)->.t;
  way["golf"="bunker"](area.a)->.b;
  make course
    osm_type=c.u(type()),
    osm_id=c.u(id()),
    name=c.u(t["name"]),
    holes=h.count(ways),
    hole_refs=h.set(t["ref"]),
    greens=g.count(ways),
    fairways=f.count(ways),
    tees=t.count(ways),
    bunkers=b.count(ways);
  out;
);"""

STOP = {
    "golf", "club", "country", "cc", "g", "gcc", "course", "courses", "and",
    "the", "of", "de", "resort", "leisure", "estate", "estates", "links",
    "golfclub", "championship", "c", "&",
}


def tokens(name: str) -> set[str]:
    words = re.findall(r"[a-z0-9]+", name.lower().replace("&", " "))
    return {w for w in words if w not in STOP and len(w) > 1}


def venues() -> list[dict]:
    """Courses in PH_Golf_Venues.md: id, name, location, hole count."""
    rows = []
    for line in VENUES_MD.read_text(encoding="utf-8").splitlines():
        m = re.match(
            r"\|\s*`(ph-crse-[a-z0-9-]+)`\s*\|\s*([^|]+?)\s*\|\s*([^|]*?)\s*\|\s*(\d+)\s*\|",
            line,
        )
        if m:
            rows.append({
                "id": m.group(1), "name": m.group(2),
                "location": m.group(3), "holes": int(m.group(4)),
            })
    seen, unique = set(), []
    for row in rows:
        if row["id"] not in seen:
            seen.add(row["id"])
            unique.append(row)
    return unique


def scan_osm() -> list[dict]:
    data = overpass.run(SCAN_QUERY, timeout=620)
    centers: dict[str, dict] = {}
    counts: dict[str, dict] = {}
    for el in data.get("elements", []):
        t = el.get("tags") or {}
        if el.get("type") in ("way", "relation") and t.get("name"):
            center = el.get("center") or {}
            centers[str(el["id"])] = {
                "osm": f"{el['type']}/{el['id']}",
                "name": t["name"],
                "lat": float(center.get("lat") or el.get("lat") or 0),
                "lon": float(center.get("lon") or el.get("lon") or 0),
            }
        elif el.get("type") == "course" and t.get("osm_id"):
            counts[str(t["osm_id"])] = t
    out = []
    for osm_id in set(centers) | set(counts):
        c = centers.get(osm_id, {})
        t = counts.get(osm_id, {})
        name = t.get("name") or c.get("name")
        if not name:
            continue
        refs = {r for r in (t.get("hole_refs") or "").split(";") if r.strip().isdigit()}
        out.append({
            "osm": c.get("osm") or f"{t.get('osm_type') or 'way'}/{osm_id}",
            "name": name,
            "lat": float(c.get("lat") or 0), "lon": float(c.get("lon") or 0),
            "hole_lines": int(t.get("holes") or 0),
            "hole_refs": sorted(int(r) for r in refs),
            "greens": int(t.get("greens") or 0),
            "fairways": int(t.get("fairways") or 0),
            "tees": int(t.get("tees") or 0),
            "bunkers": int(t.get("bunkers") or 0),
        })
    return out


def best_match(venue: dict, osm: list[dict]) -> tuple[dict | None, float]:
    """Highest name-token overlap. A sub-course suffix (after an em dash) must
    appear in the OSM name, unless the OSM course is the whole complex."""
    vt = tokens(venue["name"])
    best, best_score = None, 0.0
    for course in osm:
        ot = tokens(course["name"])
        if not vt or not ot:
            continue
        score = len(vt & ot) / len(vt | ot)
        if score > best_score:
            best, best_score = course, score
    return best, best_score


def grade(venue: dict, course: dict | None, score: float) -> str:
    if course is None or score < 0.34:
        return "Not in OSM"
    refs = set(course["hole_refs"])
    need = set(range(1, venue["holes"] + 1))
    if "—" in venue["name"] and course["hole_lines"] > venue["holes"] + 2:
        return "Complex (split by hole lines)"
    if need <= refs:
        good_shapes = course["greens"] >= venue["holes"] * 0.8 and course["fairways"] >= venue["holes"] * 0.5
        return "Ready" if good_shapes else "Ready (thin outlines)"
    if refs:
        return f"Partial ({len(refs & need)}/{venue['holes']} holes)"
    if course["greens"] or course["fairways"]:
        return "Outlines only"
    return "Boundary only"


def scan_rows() -> list[dict]:
    have = {c.course_id for c in load_courses()}
    osm = scan_osm()
    rows = []
    for venue in venues():
        if venue["id"] in have:
            continue
        course, score = best_match(venue, osm)
        rows.append({
            **venue,
            "match": course["name"] if course and score >= 0.34 else None,
            "match_score": round(score, 2),
            "osm": course if course and score >= 0.34 else None,
            "grade": grade(venue, course, score),
        })
    order = ["Ready", "Ready (thin", "Complex", "Partial", "Outlines", "Boundary", "Not"]
    rows.sort(key=lambda r: next(i for i, p in enumerate(order) if r["grade"].startswith(p)))
    return rows


def to_markdown(rows: list[dict]) -> str:
    lines = [
        "| Venue | OSM match | Holes (lines/needed) | Greens | Fairways | Bunkers | Grade |",
        "| :--- | :--- | :--- | :--- | :--- | :--- | :--- |",
    ]
    for r in rows:
        o = r["osm"] or {}
        lines.append(
            f"| `{r['id']}` {r['name']} | {r['match'] or '—'} ({r['match_score']}) "
            f"| {len(o.get('hole_refs', []))}/{r['holes']} | {o.get('greens', 0)} "
            f"| {o.get('fairways', 0)} | {o.get('bunkers', 0)} | {r['grade']} |"
        )
    counts: dict[str, int] = {}
    for r in rows:
        key = r["grade"].split(" (")[0]
        counts[key] = counts.get(key, 0) + 1
    lines.append("")
    lines.append("Totals: " + ", ".join(f"{k} {v}" for k, v in counts.items()))
    return "\n".join(lines)


def emit(venue_id: str) -> str:
    rows = {r["id"]: r for r in scan_rows()}
    row = rows.get(venue_id)
    if row is None or row["osm"] is None:
        raise SystemExit(f"{venue_id}: no OSM match")
    kind, osm_id = row["osm"]["osm"].split("/")
    # map_to_area in the same query. A precomputed area(id) is missing for
    # many course ways, which used to emit no holes.
    data = overpass.run(f"""[out:json][timeout:120];
{kind}({osm_id});
map_to_area->.a;
way["golf"="hole"](area.a);
out geom;""", timeout=150)
    holes: dict[int, tuple[float, float, float, float]] = {}
    for el in data.get("elements", []):
        ref = el.get("tags", {}).get("ref", "")
        geom = el.get("geometry") or []
        if not ref.isdigit() or len(geom) < 2:
            continue
        n = int(ref)
        if 1 <= n <= row["holes"] and n not in holes:
            holes[n] = (geom[0]["lat"], geom[0]["lon"], geom[-1]["lat"], geom[-1]["lon"])
    dart = [f'  "{row["name"]}": {{']
    md = [f"### {row['name']} (`{venue_id}`)", "", f"Source: OSM `{row['osm']['osm']}` `golf=hole` lines.", "",
          "| Hole | Tee (lat, lon) | Green (lat, lon) |", "| :--- | :--- | :--- |"]
    for n in sorted(holes):
        tl, to, gl, go = holes[n]
        dart.append(
            f"    {n}: HoleCoordinates(\n        teeLat: {tl:.6f},\n        teeLon: {to:.6f},\n"
            f"        greenLat: {gl:.6f},\n        greenLon: {go:.6f}),"
        )
        md.append(f"| {n} | {tl:.6f}, {to:.6f} | {gl:.6f}, {go:.6f} |")
    dart.append("  },")
    missing = sorted(set(range(1, row["holes"] + 1)) - set(holes))
    note = f"\n// Missing holes: {missing}\n" if missing else "\n"
    return "// Dart (ph_golf_hole_coords.dart)\n" + "\n".join(dart) + note + "\n" + "\n".join(md) + "\n"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--emit", metavar="COURSE_ID")
    args = ap.parse_args()
    if args.emit:
        print(emit(args.emit))
        return 0
    rows = scan_rows()
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    (OUT_DIR / "scan.json").write_text(json.dumps(rows, indent=2))
    (OUT_DIR / "scan.md").write_text(to_markdown(rows) + "\n")
    print(json.dumps(rows, indent=2) if args.json else to_markdown(rows))
    return 0


if __name__ == "__main__":
    sys.exit(main())
