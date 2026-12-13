#!/usr/bin/env python3
"""Waybar coffee cup. While on, a logind idle inhibitor stops hypridle from blanking or suspending."""

import json
import subprocess
import sys

UNIT = "workbench-caffeine.service"
CUP_ON = "\U000f0176"
CUP_OFF = "\U000f06ca"


def active():
    return subprocess.run(["systemctl", "--user", "--quiet", "is-active", UNIT]).returncode == 0


def toggle():
    if active():
        subprocess.run(["systemctl", "--user", "stop", UNIT], check=True)
    else:
        subprocess.run(
            [
                "systemd-run", "--user", "--quiet", "--collect", f"--unit={UNIT}",
                "systemd-inhibit", "--what=idle", "--who=Caffeine", "--why=Coffee cup is on",
                "sleep", "infinity",
            ],
            check=True,
        )
    subprocess.run(["pkill", "-RTMIN+10", "waybar"])


def status():
    on = active()
    print(json.dumps({"text": CUP_ON if on else CUP_OFF, "class": "on" if on else "off"}, ensure_ascii=False))


if __name__ == "__main__":
    toggle() if sys.argv[1:] == ["toggle"] else status()
