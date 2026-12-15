#!/usr/bin/python
"""Calendar events for the Workbench shell, read from private iCal addresses.

    calendar-events.py FROM TO        dates as YYYY-MM-DD; TO is not included

Calendars are listed in ~/.config/workbench/calendars.json:

    [{"name": "Personal", "url": "https://calendar.google.com/calendar/ical/.../basic.ics"}]

where url is a calendar's "secret address in iCal format" (Google Calendar:
Settings, the calendar, Integrate calendar), or the path of an .ics file.
The addresses are secrets: the file stays out of the dotfiles repository.

Prints one JSON line built from what is cached, then, if a calendar was due
for a fresh download, a second line with the result of that.
"""

import datetime as dt
import hashlib
import json
import os
from pathlib import Path
import re
import sys
import time
import urllib.request
import zoneinfo

from dateutil.rrule import rrulestr

CONFIG = Path(os.environ.get("WORKBENCH_CALENDARS") or Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")) / "workbench/calendars.json")
CACHE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "workbench/calendar"
FRESH_FOR = 600
UTC = dt.timezone.utc
ESCAPES = {"n": "\n", "N": "\n"}


def local_zone():
    try:
        name = os.path.realpath("/etc/localtime").split("/zoneinfo/", 1)[1]
        return zoneinfo.ZoneInfo(name)
    except (IndexError, zoneinfo.ZoneInfoNotFoundError, ValueError):
        return dt.datetime.now().astimezone().tzinfo


LOCAL = local_zone()


def zone(name):
    try:
        return zoneinfo.ZoneInfo(name)
    except (zoneinfo.ZoneInfoNotFoundError, ValueError, TypeError):
        return LOCAL


def unfold(text):
    """Content lines, with the continuation lines of a folded one joined back on."""
    lines = []
    for raw in text.splitlines():
        if raw[:1] in (" ", "\t") and lines:
            lines[-1] += raw[1:]
        elif raw:
            lines.append(raw)
    return lines


def split_line(line):
    """(NAME, {parameter: value}, value). A colon inside quotes belongs to a parameter."""
    quoted = False
    for index, char in enumerate(line):
        if char == '"':
            quoted = not quoted
        elif char == ":" and not quoted:
            break
    else:
        return line.upper(), {}, ""
    name, *parts = line[:index].split(";")
    params = {}
    for part in parts:
        key, _, value = part.partition("=")
        params[key.upper()] = value.strip('"')
    return name.upper(), params, line[index + 1:]


def text(value):
    return re.sub(r"\\(.)", lambda match: ESCAPES.get(match.group(1), match.group(1)), value)


def moment(value, params):
    """A date for an all-day value, otherwise a timezone-aware datetime."""
    value = value.strip()
    if params.get("VALUE") == "DATE" or len(value) == 8:
        return dt.datetime.strptime(value[:8], "%Y%m%d").date()
    naive = dt.datetime.strptime(value[:15], "%Y%m%dT%H%M%S")
    if value.endswith("Z"):
        return naive.replace(tzinfo=UTC)
    return naive.replace(tzinfo=zone(params.get("TZID")))


def duration(value):
    match = re.fullmatch(r"([+-])?P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?", value.strip())
    if not match:
        return dt.timedelta(0)
    weeks, days, hours, minutes, seconds = (int(part or 0) for part in match.groups()[1:])
    span = dt.timedelta(weeks=weeks, days=days, hours=hours, minutes=minutes, seconds=seconds)
    return -span if match.group(1) == "-" else span


def components(source):
    """Each VEVENT as {NAME: [(params, value), ...]}."""
    event = None
    for line in unfold(source):
        name, params, value = split_line(line)
        if name == "BEGIN" and value.upper() == "VEVENT":
            event = {}
        elif name == "END" and value.upper() == "VEVENT":
            if event is not None:
                yield event
            event = None
        elif event is not None:
            event.setdefault(name, []).append((params, value))


def first(event, name):
    return event[name][0] if name in event else ({}, "")


def stamp(when):
    """What identifies one occurrence of a repeating event."""
    return when.astimezone(UTC).isoformat() if isinstance(when, dt.datetime) else when.isoformat()


def occurrences(event, start, span, low, high):
    """Start times of the event that fall in the window, repeats included."""
    rules = [value for _, value in event.get("RRULE", [])]
    extra = [moment(part, params) for params, value in event.get("RDATE", []) for part in value.split(",")]
    if not rules and not extra:
        return [start]
    all_day = not isinstance(start, dt.datetime)
    # dateutil counts in datetimes; an all-day event repeats at midnight, in no zone.
    as_datetime = lambda when: dt.datetime.combine(when, dt.time()) if all_day else when
    try:
        rule = rrulestr("\n".join("RRULE:" + value for value in rules) or "RDATE:" + as_datetime(start).strftime("%Y%m%dT%H%M%S"), dtstart=as_datetime(start), forceset=True)
        for when in extra:
            rule.rdate(as_datetime(when))
        for params, value in event.get("EXDATE", []):
            for part in value.split(","):
                rule.exdate(as_datetime(moment(part, params)))
        if all_day:
            found = rule.between(dt.datetime.combine(low, dt.time()) - span, dt.datetime.combine(high, dt.time()), inc=True)
            return [when.date() for when in found[:1000]]
        zone_low = dt.datetime.combine(low, dt.time(), LOCAL) - span
        return rule.between(zone_low, dt.datetime.combine(high, dt.time(), LOCAL), inc=True)[:1000]
    except (ValueError, TypeError):
        # A rule dateutil will not take: show at least the first occurrence.
        return [start]


def events(source, calendar, slot, low, high):
    """Occurrences in [low, high) as dictionaries ready for JSON."""
    parsed = list(components(source))
    # A changed or cancelled single occurrence replaces the one the rule would give.
    replaced = set()
    for event in parsed:
        params, value = first(event, "RECURRENCE-ID")
        if value:
            try:
                replaced.add((first(event, "UID")[1], stamp(moment(value, params))))
            except ValueError:
                pass
    out = []
    for event in parsed:
        try:
            params, value = first(event, "DTSTART")
            start = moment(value, params)
            all_day = not isinstance(start, dt.datetime)
            end_params, end_value = first(event, "DTEND")
            if end_value:
                span = moment(end_value, end_params) - start
            elif "DURATION" in event:
                span = duration(first(event, "DURATION")[1])
            else:
                span = dt.timedelta(days=1) if all_day else dt.timedelta(0)
            if first(event, "STATUS")[1].upper() == "CANCELLED":
                continue
            uid = first(event, "UID")[1]
            override = bool(first(event, "RECURRENCE-ID")[1])
            repeats = override or "RRULE" in event or "RDATE" in event
            for when in ([start] if override else occurrences(event, start, span, low, high)):
                if not override and (uid, stamp(when)) in replaced:
                    continue
                until = when + span
                item = {
                    "id": uid + "|" + stamp(when),
                    # What every occurrence of a repeating event has in common.
                    "series": uid,
                    "repeats": repeats,
                    "title": text(first(event, "SUMMARY")[1]) or "(No title)",
                    "location": text(first(event, "LOCATION")[1]),
                    "description": text(first(event, "DESCRIPTION")[1])[:2000],
                    "link": first(event, "URL")[1],
                    "calendar": calendar,
                    "slot": slot,
                    "allDay": all_day,
                }
                if all_day:
                    if until <= low or when >= high:
                        continue
                    item["startDay"], item["endDay"] = when.isoformat(), until.isoformat()
                    item["start"] = dt.datetime.combine(when, dt.time(), LOCAL).timestamp() * 1000
                    item["end"] = dt.datetime.combine(until, dt.time(), LOCAL).timestamp() * 1000
                else:
                    if until <= dt.datetime.combine(low, dt.time(), LOCAL) or when >= dt.datetime.combine(high, dt.time(), LOCAL):
                        continue
                    item["start"], item["end"] = when.timestamp() * 1000, until.timestamp() * 1000
                out.append(item)
        except (ValueError, TypeError, OverflowError):
            continue
    return out


def cache_file(url):
    return CACHE / (hashlib.sha256(url.encode()).hexdigest()[:24] + ".ics")


def download(url):
    request = urllib.request.Request(url, headers={"User-Agent": "workbench-calendar"})
    with urllib.request.urlopen(request, timeout=15) as response:
        data = response.read(16 * 1024 * 1024 + 1)
        if len(data) > 16 * 1024 * 1024:
            raise ValueError("Calendar exceeds 16 MiB")
        body = data.decode("utf-8", "replace")
    CACHE.mkdir(parents=True, exist_ok=True, mode=0o700)
    target = cache_file(url)
    temporary = target.with_suffix(f".{os.getpid()}.tmp")
    temporary.touch(mode=0o600)
    temporary.write_text(body)
    temporary.replace(target)
    return body


def report(calendars, sources, low, high, error=""):
    found = []
    for slot, calendar in enumerate(calendars):
        if sources.get(slot) is not None:
            found += events(sources[slot], calendar.get("name") or f"Calendar {slot + 1}", slot, low, high)
    found.sort(key=lambda item: (item["start"], not item["allDay"], item["title"]))
    print(json.dumps({"configured": True, "error": error, "events": found}, ensure_ascii=False), flush=True)


def main():
    low, high = (dt.date.fromisoformat(value) for value in sys.argv[1:3])
    try:
        calendars = [entry for entry in json.loads(CONFIG.read_text()) if isinstance(entry, dict) and entry.get("url")]
    except (OSError, ValueError):
        calendars = []
    if not calendars:
        print(json.dumps({"configured": False, "error": "", "events": []}), flush=True)
        return

    sources, due = {}, []
    for slot, calendar in enumerate(calendars):
        url = calendar["url"]
        if url.startswith("http://"):
            continue
        if not url.startswith("https://"):
            # A local .ics file is read as it is, every time.
            try:
                sources[slot] = Path(url.removeprefix("file://")).expanduser().read_text(errors="replace")
            except OSError:
                sources[slot] = None
            continue
        cached = cache_file(url)
        if cached.exists():
            sources[slot] = cached.read_text(errors="replace")
        if not cached.exists() or time.time() - cached.stat().st_mtime > FRESH_FOR:
            due.append(slot)
    report(calendars, sources, low, high)

    failed = []
    for slot in due:
        try:
            sources[slot] = download(calendars[slot]["url"])
        except Exception:
            failed.append(calendars[slot].get("name") or f"Calendar {slot + 1}")
    if due:
        report(calendars, sources, low, high, "Could not reach " + ", ".join(failed) if failed else "")


if __name__ == "__main__":
    main()
