#!/usr/bin/env python3
"""Apply Kraken's Workbench themes and Plex fonts, preserving other preferences."""

import configparser
from datetime import datetime
import io
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import tomllib

ROOT = Path(__file__).resolve().parent
USER = Path.home()
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME", USER / ".config"))
BACKUP = Path(os.environ.get("XDG_STATE_HOME", USER / ".local/state")) / "dotfiles/backups" / (
    "appearance-" + datetime.now().strftime("%Y%m%d-%H%M%S-%f")
)


def backup(path):
    if path.exists() or path.is_symlink():
        saved = BACKUP / path.relative_to(USER)
        saved.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(path, saved)


def write(path, text):
    old = path.read_text() if path.exists() else None
    if old == text:
        return
    backup(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", dir=path.parent, delete=False) as stream:
        stream.write(text)
        temporary = Path(stream.name)
    try:
        if (path.read_text() if path.exists() else None) != old:
            raise RuntimeError(f"Configuration changed during update: {path}")
        temporary.chmod(path.stat().st_mode & 0o777 if path.exists() else 0o644)
        temporary.replace(path.resolve() if path.is_symlink() else path)
    finally:
        temporary.unlink(missing_ok=True)
    print(f"updated {path}")


def link(source, target):
    if source.resolve() == target.resolve():
        return
    if target.is_dir() and not target.is_symlink():
        raise RuntimeError(f"Refusing to replace directory: {target}")
    backup(target)
    target.parent.mkdir(parents=True, exist_ok=True)
    target.unlink(missing_ok=True)
    target.symlink_to(source)
    print(f"linked  {target}")


def ini(path, section, updates):
    parser = configparser.ConfigParser(interpolation=None, delimiters=("=",))
    parser.optionxform = str
    if path.exists():
        parser.read(path)
    if not parser.has_section(section):
        parser.add_section(section)
    if all(parser.get(section, key, fallback=None) == value for key, value in updates.items()):
        return
    for key, value in updates.items():
        parser.set(section, key, value)
    output = io.StringIO()
    parser.write(output, space_around_delimiters=False)
    write(path, output.getvalue())


def set_chatgpt():
    # Native desktop settings are stored under [desktop] in Codex's config.toml.
    # Merge only this profile's keys; never put the full user config in dotfiles.
    profile = json.loads((ROOT / "config/workbench/chatgpt.json").read_text())
    path = Path(os.environ.get("CODEX_HOME", USER / ".codex")) / "config.toml"
    original = path.read_text() if path.exists() else ""
    before = tomllib.loads(original)
    if all(before.get("desktop", {}).get(k) == v for k, v in profile.items()):
        return
    blocks = re.split(r"(?=^\[)", original, flags=re.MULTILINE)
    prefixes = ["desktop." + key for key, value in profile.items() if isinstance(value, dict)]
    kept = []
    for block in blocks:
        match = re.match(r"\[([^\]\n]+)\]", block)
        section = match.group(1) if match else None
        if section and any(section == prefix or section.startswith(prefix + ".") for prefix in prefixes):
            continue
        if section == "desktop":
            block = re.sub(r'^appearanceTheme\s*=.*\n?', '', block, flags=re.MULTILINE)
            block = block.replace("[desktop]", '[desktop]\nappearanceTheme = "system"', 1)
        kept.append(block)
    result = "".join(kept).rstrip() + "\n"
    if "desktop" not in before:
        result += '\n[desktop]\nappearanceTheme = "system"\n'

    def tables(prefix, values):
        output = "\n[" + prefix + "]\n"
        for key, value in values.items():
            if not isinstance(value, dict):
                output += f"{key} = {json.dumps(value)}\n"
        for key, value in values.items():
            if isinstance(value, dict):
                output += tables(prefix + "." + key, value)
        return output

    for key, value in profile.items():
        if isinstance(value, dict):
            result += tables("desktop." + key, value)
    expected = {**before, "desktop": {**before.get("desktop", {}), **profile}}
    if tomllib.loads(result) != expected:
        raise RuntimeError("Refusing to change unrelated ChatGPT settings")
    write(path, result)


def main():
    for family in ("IBM Plex Serif", "IBM Plex Mono"):
        matched = subprocess.check_output(["fc-match", "--format", "%{family}", family], text=True)
        if family not in matched.split(","):
            raise RuntimeError(f"Install {family} before applying this configuration")

    theme_roots = [USER / ".themes", Path(os.environ.get("XDG_DATA_HOME", USER / ".local/share")) / "themes"]
    theme_roots.extend(Path(path) / "themes" for path in os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":"))
    if not any((path / "Adwaita-dark/gtk-3.0/gtk.css").is_file() for path in theme_roots):
        raise RuntimeError("Install gnome-themes-extra (Adwaita-dark) before applying this configuration")
    if not (shutil.which("xsettingsd") or (USER / ".local/bin/xsettingsd").is_file()):
        raise RuntimeError("Install xsettingsd before applying this configuration")

    directories = ["ghostty", "nvim", "fish", "waybar", "wofi", "swaync", "dunst", "fontconfig", "gtk-3.0/workbench", "xsettingsd"]
    for directory in directories:
        for source in sorted((ROOT / "config" / directory).rglob("*")):
            if source.is_file() and "__pycache__" not in source.parts and source.suffix != ".pyc":
                link(source, CONFIG / source.relative_to(ROOT / "config"))
    for relative in ["Code/User/settings.json", "hypr/hyprlock.conf", "zellij/config.kdl"]:
        link(ROOT / "config" / relative, CONFIG / relative)
    link(ROOT / "config/systemd/user/workbench-xsettings.service", CONFIG / "systemd/user/workbench-xsettings.service")
    link(ROOT / "config/systemd/user/swaync.service.d/override.conf", CONFIG / "systemd/user/swaync.service.d/override.conf")
    link(ROOT / "config/workbench/session-start", CONFIG / "workbench/session-start")
    extension = ROOT / "apps/vscode/workbench-themes"
    for source in extension.rglob("*"):
        if source.is_file():
            link(source, USER / ".vscode/extensions/workbench.workbench-themes-0.1.0" / source.relative_to(extension))

    for version in ("gtk-3.0", "gtk-4.0"):
        ini(CONFIG / version / "settings.ini", "Settings", {"gtk-font-name": "IBM Plex Serif 11"})
    for key, value in {"font-name": "IBM Plex Serif 11", "document-font-name": "IBM Plex Serif 11", "monospace-font-name": "IBM Plex Mono 11"}.items():
        subprocess.run(["/usr/bin/gsettings", "set", "org.gnome.desktop.interface", key, value], check=True)
    subprocess.run(["/usr/bin/gsettings", "set", "org.gnome.desktop.wm.preferences", "titlebar-font", "IBM Plex Serif Bold 11"], check=True)
    ini(CONFIG / "kdeglobals", "General", {
        key: family + ",11,-1,5,50,0,0,0,0,0"
        for key, family in {"font": "IBM Plex Serif", "fixed": "IBM Plex Mono", "menuFont": "IBM Plex Serif", "smallestReadableFont": "IBM Plex Serif", "toolBarFont": "IBM Plex Serif"}.items()
    })
    xsettings = CONFIG / "xsettingsd/xsettingsd.conf"
    text = xsettings.read_text() if xsettings.exists() else ""
    text = re.sub(r'^(?:Net|Gtk)/FontName\s+.*\n?', '', text, flags=re.MULTILINE)
    write(xsettings, text.rstrip() + '\nGtk/FontName "IBM Plex Serif 11"\n')
    set_chatgpt()
    subprocess.run(["python3", str(ROOT / "apps/claude/install.py"), "--quiet"], check=True)

    registry = CONFIG / "obsidian/obsidian.json"
    if registry.exists():
        for vault in json.loads(registry.read_text()).get("vaults", {}).values():
            folder = Path(vault["path"])
            if (folder / ".obsidian").is_dir():
                subprocess.run(["python3", str(ROOT / "config/obsidian/install.py"), str(folder)], check=True)
    subprocess.run(["fc-cache", "-f"], check=True)
    subprocess.run(["python3", str(CONFIG / "waybar/scripts/appearance.py"), "sync"], check=True)
    subprocess.run(["systemctl", "--user", "daemon-reload"], check=True)
    subprocess.run(["systemctl", "--user", "enable", "--now", "workbench-xsettings.service"], check=True)
    print("Workbench themes and Plex fonts applied. Running apps may need a reload.")
    if BACKUP.exists():
        print(f"Previous settings saved in {BACKUP}")


if __name__ == "__main__":
    main()
