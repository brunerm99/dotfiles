#!/usr/bin/python
"""World clock data for the Workbench shell: saved cities, their UTC offsets, and city search.

The shell cannot resolve timezones itself, so it asks this script for each saved
city's current offset and ticks the clocks locally against it.
"""

import datetime as dt
import json
import os
from pathlib import Path
import sys
import zoneinfo


CONFIG = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
STORE = CONFIG / "workbench/world-clock.json"
CITIES = Path(__file__).resolve().parent / "cities.tsv"
REGIONS = {"Africa", "America", "Antarctica", "Arctic", "Asia", "Atlantic", "Australia", "Europe", "Indian", "Pacific"}


def zone_city(zone):
    return zone.split("/")[-1].replace("_", " ")


def key(entry):
    return f"{entry['zone']}|{entry['label']}"


def load():
    """Saved entries as {"zone", "label"}. Older stores hold bare zone names."""
    try:
        saved = json.loads(STORE.read_text())
    except FileNotFoundError:
        saved = [
            {"zone": "America/Denver", "label": "Denver"},
            {"zone": "Europe/Berlin", "label": "Munich"},
            {"zone": "America/Chicago", "label": "Austin"},
            {"zone": "Asia/Bangkok", "label": "Bangkok"},
        ]
    except (OSError, json.JSONDecodeError):
        saved = []
    known = zoneinfo.available_timezones()
    entries = []
    for item in saved if isinstance(saved, list) else []:
        if isinstance(item, str):
            item = {"zone": item}
        if isinstance(item, dict) and item.get("zone") in known:
            entries.append({"zone": item["zone"], "label": str(item.get("label") or zone_city(item["zone"]))})
    return entries


def save(entries):
    STORE.parent.mkdir(parents=True, exist_ok=True)
    temporary = STORE.with_name(f".{STORE.name}.{os.getpid()}.tmp")
    try:
        temporary.write_text(json.dumps(entries, indent=2, ensure_ascii=False) + "\n")
        temporary.replace(STORE)
    finally:
        temporary.unlink(missing_ok=True)


def facts(zone, now):
    there = now.astimezone(zoneinfo.ZoneInfo(zone))
    return {"abbr": there.tzname() or "", "offset": round(there.utcoffset().total_seconds() / 60)}


def state():
    now = dt.datetime.now(dt.timezone.utc)
    zones = [{**entry, "key": key(entry), **facts(entry["zone"], now)} for entry in load()]
    zones.sort(key=lambda zone: (zone["offset"], zone["label"]))
    here = now.astimezone()
    return {
        "here": {"abbr": here.tzname() or "", "offset": round(here.utcoffset().total_seconds() / 60)},
        "zones": zones,
    }


def catalogue():
    """(label, region, zone, listed) for every listed city, then every remaining tz database zone."""
    known = zoneinfo.available_timezones()
    rows = []
    try:
        lines = CITIES.read_text().splitlines()
    except OSError:
        lines = []
    for line in lines:
        if not line or line.startswith("#"):
            continue
        zone, country, cities = line.split("\t")
        if zone not in known:
            continue
        for entry in cities.split(";"):
            name, _, area = entry.strip().partition(", ")
            rows.append((name, f"{area}, {country}" if area else country, zone, True))
    listed = {(label.casefold(), zone) for label, _region, zone, _listed in rows}
    for zone in sorted(known):
        if zone != "UTC" and zone.split("/")[0] not in REGIONS:
            continue
        if (zone_city(zone).casefold(), zone) not in listed:
            rows.append((zone_city(zone), zone.split("/")[0] if "/" in zone else "", zone, False))
    return rows


def search(query, limit=8):
    """Cities whose name, region or zone contains every word, or whose abbreviation equals the query."""
    words = query.casefold().replace("_", " ").replace("/", " ").replace(",", " ").split()
    if not words:
        return []
    now = dt.datetime.now(dt.timezone.utc)
    saved = {key(entry) for entry in load()}
    cache = {}
    ranked = []
    for order, (label, region, zone, listed) in enumerate(catalogue()):
        info = cache.get(zone) or cache.setdefault(zone, facts(zone, now))
        name = label.casefold()
        # A listed city is found by its own name and region; only a bare tz zone is found by zone name.
        haystack = f"{name} {region.casefold()}" if listed else f"{name} {zone.casefold().replace('_', ' ').replace('/', ' ')}"
        if all(word in haystack for word in words):
            if name.startswith(words[0]):
                rank = 0
            elif any(part.startswith(words[0]) for part in name.split()):
                rank = 1
            elif words[0] in name:
                rank = 2
            else:
                rank = 3
        elif len(words) == 1 and words[0] == info["abbr"].casefold():
            rank = 4
        else:
            continue
        entry = {"label": label, "region": region, "zone": zone}
        ranked.append((rank, order, {**entry, "saved": key(entry) in saved, **info}))
    ranked.sort(key=lambda item: item[:2])
    return [item[2] for item in ranked[:limit]]


def main():
    action = sys.argv[1] if len(sys.argv) > 1 else "state"
    if action == "state":
        print(json.dumps(state(), ensure_ascii=False))
        return 0
    if action == "search":
        print(json.dumps(search(" ".join(sys.argv[2:])), ensure_ascii=False))
        return 0
    if action == "add" and len(sys.argv) in (3, 4):
        zone = sys.argv[2]
        if zone not in zoneinfo.available_timezones():
            print(f"Unknown timezone: {zone}", file=sys.stderr)
            return 1
        entry = {"zone": zone, "label": sys.argv[3] if len(sys.argv) == 4 else zone_city(zone)}
        entries = load()
        if key(entry) not in {key(saved) for saved in entries}:
            save([*entries, entry])
        return 0
    if action == "remove" and len(sys.argv) == 3:
        save([entry for entry in load() if sys.argv[2] not in (key(entry), entry["zone"])])
        return 0
    print(f"Usage: {Path(sys.argv[0]).name} [state|search QUERY|add ZONE [LABEL]|remove KEY]", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
