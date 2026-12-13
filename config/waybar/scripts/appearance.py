#!/usr/bin/env python3
"""Waybar's Workbench light/dark switch. System-following apps update over D-Bus."""

import argparse
import configparser
import fcntl
import io
import json
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import tempfile

CONFIG = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))
SCHEMA = "org.gnome.desktop.interface"


def current_mode():
    value = subprocess.check_output(["/usr/bin/gsettings", "get", SCHEMA, "color-scheme"], text=True)
    return "dark" if "prefer-dark" in value else "light"


def gtk_preference(version, mode):
    path = CONFIG / version / "settings.ini"
    parser = configparser.ConfigParser(interpolation=None, delimiters=("=",))
    parser.optionxform = str
    if path.exists():
        parser.read(path)
    if not parser.has_section("Settings"):
        parser.add_section("Settings")
    values = {
        "gtk-theme-name": "Adwaita-dark" if mode == "dark" else "Adwaita",
        "gtk-application-prefer-dark-theme": "1" if mode == "dark" else "0",
    }
    if all(parser.get("Settings", key, fallback=None) == value for key, value in values.items()):
        return
    for key, value in values.items():
        parser.set("Settings", key, value)
    output = io.StringIO()
    parser.write(output, space_around_delimiters=False)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(output.getvalue())


def select_palette(mode):
    target = CONFIG / "waybar" / "themes" / (mode + ".css")
    if not target.is_file():
        raise RuntimeError(f"Missing Waybar palette: {target}")
    changed = False
    for relative in ["waybar/colors.css", "wofi/colors.css"]:
        selected = CONFIG / relative
        if selected.is_symlink() and selected.resolve() == target.resolve():
            continue
        if selected.exists() and not selected.is_symlink():
            raise RuntimeError(f"Refusing to replace a custom stylesheet: {selected}")
        selected.parent.mkdir(parents=True, exist_ok=True)
        temporary = selected.with_name(f".colors-{os.getpid()}.css")
        try:
            temporary.symlink_to(target)
            temporary.replace(selected)
        finally:
            temporary.unlink(missing_ok=True)
        changed = True
    return changed


def sync_xsettings(mode):
    """Publish the same preference to GTK/Electron's legacy X11 settings path."""
    path = CONFIG / "xsettingsd/xsettingsd.conf"
    text = path.read_text() if path.exists() else ""
    values = {
        "Net/ThemeName": json.dumps("Adwaita-dark" if mode == "dark" else "Adwaita"),
        "Gtk/ApplicationPreferDarkTheme": "1" if mode == "dark" else "0",
        "Gtk/FontName": '"IBM Plex Serif 11"',
    }
    text = re.sub(r'^Net/FontName\s+.*\n?', '', text, flags=re.MULTILINE)
    for key, value in values.items():
        pattern = r'^' + re.escape(key) + r'\s+.*$'
        line = key + " " + value
        if re.search(pattern, text, flags=re.MULTILINE):
            text = re.sub(pattern, lambda match: line, text, flags=re.MULTILINE)
        else:
            text = text.rstrip() + "\n" + line + "\n"
    path.parent.mkdir(parents=True, exist_ok=True)
    if not path.exists() or path.read_text() != text:
        temporary = path.with_name(f".xsettingsd-{os.getpid()}.conf")
        temporary.write_text(text)
        temporary.replace(path)
    result = subprocess.run(["pgrep", "-u", str(os.getuid()), "-x", "xsettingsd"], capture_output=True, text=True)
    for pid in result.stdout.split():
        try:
            os.kill(int(pid), signal.SIGHUP)
        except ProcessLookupError:
            pass


def select_claude_theme(mode):
    """Claude Code cannot pair custom light/dark themes itself, so select the matching one."""
    claude = Path(os.environ.get("CLAUDE_CONFIG_DIR", Path.home() / ".claude"))
    if not (claude / "themes" / f"workbench-{mode}.json").exists():
        return
    path = claude / "settings.json"
    settings = json.loads(path.read_text()) if path.exists() else {}
    theme = f"custom:workbench-{mode}"
    if settings.get("theme") == theme:
        return
    settings["theme"] = theme
    temporary = path.with_name(f".settings-{os.getpid()}.json")
    temporary.write_text(json.dumps(settings, indent=2) + "\n")
    temporary.replace(path)


def reload_bar():
    result = subprocess.run(["pgrep", "-u", str(os.getuid()), "-x", "waybar"], capture_output=True, text=True)
    for pid in result.stdout.split():
        try:
            os.kill(int(pid), signal.SIGUSR2)
        except ProcessLookupError:
            pass
    # The Quickshell bar re-reads the palette on request.
    if shutil.which("qs"):
        subprocess.run(
            ["qs", "ipc", "call", "theme", "reload"],
            check=False,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )


def reload_notifications():
    """Restyle SwayNC, if it is the one drawing notifications. The Quickshell bar follows the palette itself."""
    client = shutil.which("swaync-client")
    # The client waits forever for a daemon that is not there, so ask first.
    running = subprocess.run(
        ["pgrep", "-u", str(os.getuid()), "-x", "swaync|swaync-workbenc"],
        capture_output=True,
    ).returncode == 0
    if not client or not running:
        return
    try:
        subprocess.run(
            [client, "--reload-css"],
            check=False,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=5,
        )
    except subprocess.TimeoutExpired:
        pass


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["status", "toggle", "light", "dark", "sync"])
    action = parser.parse_args().action
    mode = current_mode()
    if action == "status":
        print(json.dumps({
            "text": "󰖨" if mode == "dark" else "󰖔",
            "alt": mode,
            "class": mode,
            "tooltip": f"Switch to {'light' if mode == 'dark' else 'dark'} mode",
        }))
        return
    runtime = Path(os.environ.get("XDG_RUNTIME_DIR", tempfile.gettempdir()))
    with (runtime / f"workbench-appearance-{os.getuid()}.lock").open("w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        mode = current_mode()
        if action == "toggle":
            mode = "light" if mode == "dark" else "dark"
        elif action in ("light", "dark"):
            mode = action
        changed = select_palette(mode)
        subprocess.run(["/usr/bin/gsettings", "set", SCHEMA, "color-scheme", "prefer-" + mode], check=True)
        subprocess.run(["/usr/bin/gsettings", "set", SCHEMA, "gtk-theme", "Adwaita-dark" if mode == "dark" else "Adwaita"], check=True)
        for version in ("gtk-3.0", "gtk-4.0"):
            gtk_preference(version, mode)
        sync_xsettings(mode)
        select_claude_theme(mode)
        if action != "sync" or changed:
            reload_bar()
            reload_notifications()


if __name__ == "__main__":
    main()
