#!/usr/bin/python
"""Quick system figures for the Workbench shell: one JSON line every two seconds.

Processor and graphics load, memory, temperatures, and how full each disk is.
Runs until its output is closed.
"""

import json
import os
from pathlib import Path
import time

DISK_TYPES = {"ext2", "ext3", "ext4", "btrfs", "xfs", "f2fs", "zfs", "bcachefs", "ntfs", "ntfs3", "exfat", "vfat", "fuseblk"}
# Smaller than this is a boot or firmware partition, not somewhere files go.
SMALLEST_DISK = 2 * 1024**3


def number(path):
    try:
        return int(Path(path).read_text())
    except (OSError, ValueError):
        return None


def cpu_times():
    fields = [int(value) for value in Path("/proc/stat").read_text().splitlines()[0].split()[1:9]]
    idle = fields[3] + fields[4]
    return sum(fields), idle


def memory():
    values = {}
    for line in Path("/proc/meminfo").read_text().splitlines():
        key, _, rest = line.partition(":")
        values[key] = int(rest.split()[0]) * 1024
    return values["MemTotal"] - values["MemAvailable"], values["MemTotal"]


def temperature(name):
    """The first sensor of the hwmon device with this driver name, in degrees."""
    for device in sorted(Path("/sys/class/hwmon").glob("hwmon*")):
        try:
            if (device / "name").read_text().strip() == name:
                value = number(device / "temp1_input")
                if value is not None:
                    return value / 1000
        except OSError:
            pass
    return None


def graphics():
    """Prefer utilization where provided; i915 exposes frequency instead."""
    best = None
    clock = None
    for card in Path("/sys/class/drm").glob("card[0-9]"):
        device = card / "device"
        busy = number(device / "gpu_busy_percent")
        total = number(device / "mem_info_vram_total")
        if busy is None or total is None:
            gt = card / "gt/gt0"
            mhz = number(gt / "rps_act_freq_mhz")
            limit = number(gt / "rps_max_freq_mhz")
            if mhz is not None and limit:
                clock = {"mhz": mhz, "maxMhz": limit}
            continue
        if best is None or total > best["vramTotal"]:
            sensors = sorted(device.glob("hwmon/hwmon*/temp1_input"))
            reading = number(sensors[0]) if sensors else None
            best = {
                "busy": busy,
                "vramUsed": number(device / "mem_info_vram_used") or 0,
                "vramTotal": total,
                "temp": reading / 1000 if reading is not None else None,
            }
    return best or clock


def disks():
    """One entry per real disk, at its shortest mount point, as df would count it."""
    found = {}
    for line in Path("/proc/self/mounts").read_text().splitlines():
        source, mount, kind = line.split()[:3]
        if kind not in DISK_TYPES:
            continue
        mount = mount.replace("\\040", " ")
        if source not in found or len(mount) < len(found[source]):
            found[source] = mount
    entries = []
    for mount in found.values():
        try:
            stat = os.statvfs(mount)
        except OSError:
            continue
        size = stat.f_blocks * stat.f_frsize
        used = (stat.f_blocks - stat.f_bfree) * stat.f_frsize
        free = stat.f_bavail * stat.f_frsize
        if size < SMALLEST_DISK:
            continue
        entries.append({"mount": mount, "used": used, "size": size, "percent": 100 * used / (used + free) if used + free else 0})
    return sorted(entries, key=lambda entry: entry["mount"])


def main():
    total, idle = cpu_times()
    time.sleep(0.25)
    while True:
        new_total, new_idle = cpu_times()
        span = new_total - total
        busy = 100 * (span - (new_idle - idle)) / span if span else 0
        total, idle = new_total, new_idle
        used, installed = memory()
        figures = {
            "cpu": busy,
            "cpuTemp": temperature("k10temp") or temperature("coretemp"),
            "memUsed": used,
            "memTotal": installed,
            "gpu": graphics(),
            "disks": disks(),
            "uptime": float(Path("/proc/uptime").read_text().split()[0]),
        }
        try:
            print(json.dumps(figures), flush=True)
        except BrokenPipeError:
            return
        time.sleep(2)


if __name__ == "__main__":
    main()
