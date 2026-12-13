#!/usr/bin/python
"""Waybar status and a compact Tailscale machine panel for Workbench."""

import datetime as dt
import json
import os
from pathlib import Path
import re
import subprocess
import sys


TAILSCALE = "/usr/bin/tailscale"
WL_COPY = "/usr/bin/wl-copy"
ZENITY = "/usr/bin/zenity"
NOTIFY_SEND = "/usr/bin/notify-send"
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))


def ipv4(addresses):
    return next((str(address) for address in addresses or [] if "." in str(address)), "")


def clean_dns(name):
    return str(name or "").rstrip(".")


def display_name(node):
    return str(node.get("HostName") or clean_dns(node.get("DNSName")).split(".")[0] or "Unknown")


def tailscale_status():
    try:
        result = subprocess.run(
            [TAILSCALE, "status", "--json"],
            capture_output=True,
            check=False,
            text=True,
            timeout=4,
        )
    except (FileNotFoundError, subprocess.TimeoutExpired) as error:
        return {"available": False, "error": str(error), "state": "Unavailable", "peers": []}

    if result.returncode != 0:
        message = result.stderr.strip() or result.stdout.strip() or "Tailscale status is unavailable"
        return {"available": True, "error": message, "state": "Unavailable", "peers": []}

    try:
        raw = json.loads(result.stdout)
    except json.JSONDecodeError as error:
        return {"available": True, "error": str(error), "state": "Unavailable", "peers": []}

    state = str(raw.get("BackendState") or "Unknown")
    self_node = raw.get("Self") or {}
    peer_map = raw.get("Peer") or {}
    peers = list(peer_map.values()) if isinstance(peer_map, dict) else list(peer_map)
    peers.sort(key=lambda peer: (not bool(peer.get("Online")), display_name(peer).casefold()))
    return {
        "available": True,
        "error": "",
        "state": state,
        "connected": state == "Running",
        "self": self_node,
        "peers": peers,
    }


def waybar_status():
    status = tailscale_status()
    state = status.get("state", "Unavailable")
    connected = bool(status.get("connected"))
    self_node = status.get("self") or {}
    peers = status.get("peers") or []
    own_ip = ipv4(self_node.get("TailscaleIPs"))
    own_name = display_name(self_node) if self_node else "This device"
    online = sum(bool(peer.get("Online")) for peer in peers)

    if connected:
        css_class = "connected"
        headline = "Tailscale connected"
    elif state == "NeedsLogin":
        css_class = "attention"
        headline = "Tailscale needs login"
    elif status.get("available"):
        css_class = "disconnected"
        headline = "Tailscale disconnected"
    else:
        css_class = "unavailable"
        headline = "Tailscale unavailable"

    details = [headline]
    if own_ip:
        details.append(f"{own_name} · {own_ip}")
    if peers:
        details.append(f"{online} of {len(peers)} machines online")
    print(json.dumps({
        "text": "󰌷",
        "alt": state.lower(),
        "class": css_class,
        "tooltip": "\n".join(details),
    }))


def waybar_image():
    status = tailscale_status()
    connected = bool(status.get("connected"))
    self_node = status.get("self") or {}
    peers = status.get("peers") or []
    own_ip = ipv4(self_node.get("TailscaleIPs"))
    own_name = display_name(self_node) if self_node else "This device"
    online = sum(bool(peer.get("Online")) for peer in peers)
    palette = load_palette()

    if connected:
        color = palette["foreground"]
        opacities = (0.2, 0.2, 0.2, 1, 1, 1, 0.2, 1, 0.2)
        headline = "Tailscale connected"
        icon_state = "connected"
    else:
        color = palette["muted"]
        opacities = (1,) * 9
        headline = "Tailscale needs login" if status.get("state") == "NeedsLogin" else "Tailscale disconnected"
        icon_state = "disconnected"

    centers = (
        (3.8696, 3.69865), (13.0879, 3.69865), (22.1919, 3.69865),
        (3.8696, 12.8599), (13.0879, 12.8599), (22.1919, 12.8599),
        (3.8696, 22.1919), (13.0879, 22.1919), (22.1919, 22.1919),
    )
    circles = "\n".join(
        f'  <circle cx="{x}" cy="{y}" r="3.07273" fill="{color}" fill-opacity="{opacity}"/>'
        for (x, y), opacity in zip(centers, opacities)
    )
    svg = (
        '<svg width="26" height="26" viewBox="0 0 26 26" fill="none" '
        'xmlns="http://www.w3.org/2000/svg">\n'
        f"{circles}\n"
        "</svg>\n"
    )

    runtime = Path(os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}"))
    icon = runtime / f"workbench-tailscale-{icon_state}-{color.lstrip('#')}.svg"
    try:
        if not icon.exists() or icon.read_text() != svg:
            temporary = icon.with_name(f".{icon.name}.{os.getpid()}.tmp")
            try:
                temporary.write_text(svg)
                temporary.replace(icon)
            finally:
                temporary.unlink(missing_ok=True)
    except OSError:
        print("")
        print("Tailscale icon unavailable")
        return

    details = [headline]
    if own_ip:
        details.append(f"{own_name} · {own_ip}")
    if peers:
        details.append(f"{online} of {len(peers)} machines online")
    print(icon)
    print(" · ".join(details))


def notify(summary, body, urgency="normal"):
    if not Path(NOTIFY_SEND).exists():
        return
    subprocess.run(
        [NOTIFY_SEND, "--app-name=Tailscale", f"--urgency={urgency}", summary, body],
        check=False,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )


def send_files(target, name):
    separator = "\x1f"
    picker = subprocess.run(
        [
            ZENITY,
            "--file-selection",
            "--multiple",
            f"--separator={separator}",
            f"--title=Send over Tailscale to {name}",
        ],
        capture_output=True,
        check=False,
        text=True,
    )
    if picker.returncode != 0:
        return 0 if picker.returncode == 1 else picker.returncode

    files = [path for path in picker.stdout.rstrip("\n").split(separator) if path]
    if not files:
        return 0

    result = subprocess.run(
        [TAILSCALE, "file", "cp", "--update-interval=0", *files, f"{target}:"],
        capture_output=True,
        check=False,
        text=True,
    )
    if result.returncode == 0:
        noun = "file" if len(files) == 1 else "files"
        notify("Sent over Tailscale", f"Sent {len(files)} {noun} to {name}.")
    else:
        message = result.stderr.strip().splitlines()
        detail = message[-1] if message else "Tailscale could not send the selected files."
        notify(f"Could not send to {name}", detail, "critical")
    return result.returncode


def load_palette():
    palette = {
        "background": "#1e2c31",
        "foreground": "#d4d0cc",
        "muted": "#8fa3ab",
        "accent": "#f07828",
        "active": "#f09050",
        "warning": "#e0a050",
        "critical": "#fc6255",
        "good": "#44d47a",
    }
    path = CONFIG / "waybar/colors.css"
    try:
        for name, value in re.findall(r"@define-color\s+([\w-]+)\s+(#[0-9a-fA-F]{6})\s*;", path.read_text()):
            palette[name] = value
    except OSError:
        pass
    return palette


def hex_rgb(value):
    value = value.lstrip("#")
    return tuple(int(value[index:index + 2], 16) / 255 for index in (0, 2, 4))


def human_last_seen(value):
    if not value or str(value).startswith("0001-"):
        return "Offline"
    try:
        seen = dt.datetime.fromisoformat(str(value).replace("Z", "+00:00"))
        elapsed = max(dt.timedelta(), dt.datetime.now(dt.timezone.utc) - seen)
    except (TypeError, ValueError):
        return "Offline"
    seconds = int(elapsed.total_seconds())
    if seconds < 90:
        return "Offline · seen just now"
    if seconds < 3600:
        return f"Offline · seen {seconds // 60}m ago"
    if seconds < 172800:
        return f"Offline · seen {seconds // 3600}h ago"
    return f"Offline · seen {seconds // 86400}d ago"


def run_panel():
    layer_shell = "/usr/lib/libgtk4-layer-shell.so"
    preloaded = os.environ.get("LD_PRELOAD", "").split(":")
    if Path(layer_shell).exists() and layer_shell not in preloaded:
        environment = os.environ.copy()
        environment["LD_PRELOAD"] = ":".join([layer_shell, *filter(None, preloaded)])
        os.execve(
            sys.executable,
            [sys.executable, str(Path(__file__).resolve()), *sys.argv[1:]],
            environment,
        )

    import gi

    gi.require_version("Gtk", "4.0")
    gi.require_version("Gdk", "4.0")
    gi.require_version("Gtk4LayerShell", "1.0")
    from gi.repository import Gdk, Gio, GLib, Gtk, Gtk4LayerShell

    palette = load_palette()

    css = f"""
        @define-color background {palette['background']};
        @define-color foreground {palette['foreground']};
        @define-color muted {palette['muted']};
        @define-color accent {palette['accent']};
        @define-color active {palette['active']};
        @define-color warning {palette['warning']};
        @define-color critical {palette['critical']};
        @define-color good {palette['good']};

        window.tailscale-window {{ background: transparent; }}
        .tailscale-panel {{
            background: alpha(@background, 0.97);
            border: 1px solid alpha(@active, 0.36);
            border-radius: 12px;
            box-shadow: 0 6px 22px alpha(#000000, 0.48);
            padding: 16px;
            color: @foreground;
            font-family: "IBM Plex Serif", sans-serif;
            font-size: 12pt;
        }}
        .panel-title {{
            padding: 4px 0 2px 0;
            font-size: 16pt;
            font-weight: 700;
            color: @foreground;
        }}
        .panel-meta {{ padding: 1px 0; font-size: 10.5pt; color: @muted; }}
        .section-title {{
            margin-top: 4px;
            font-family: "IBM Plex Mono", monospace;
            font-size: 9pt;
            font-weight: 700;
            letter-spacing: 1.5px;
            color: @muted;
        }}
        .peer-row {{ padding: 8px 5px; border-radius: 8px; }}
        .peer-row:hover {{ background: alpha(@foreground, 0.06); }}
        .peer-name {{ font-weight: 600; color: @foreground; }}
        .peer-meta {{ font-family: "IBM Plex Mono", monospace; font-size: 9.5pt; color: @muted; }}
        .online-dot {{ color: @good; font-size: 11pt; }}
        .offline-dot {{ color: alpha(@muted, 0.55); font-size: 11pt; }}
        separator {{ background: alpha(@foreground, 0.14); min-height: 1px; margin: 11px 0; }}
        button.icon-button {{
            background: transparent;
            color: @foreground;
            border: 1px solid alpha(@foreground, 0.16);
            border-radius: 7px;
            box-shadow: none;
            padding: 5px 8px;
            min-width: 24px;
            min-height: 24px;
            font-family: "IBM Plex Mono", monospace;
        }}
        button.icon-button:hover {{
            color: @accent;
            border-color: alpha(@accent, 0.65);
            background: alpha(@accent, 0.08);
        }}
        .feedback {{ color: @good; font-size: 10pt; margin-top: 8px; }}
        .error {{ color: @critical; }}
    """

    os_icons = {
        "linux": "󰌽",
        "macos": "󰀵",
        "ios": "󰀷",
        "windows": "󰍲",
        "android": "󰀲",
    }

    class TailscaleMark(Gtk.DrawingArea):
        def __init__(self, connected):
            super().__init__()
            self.connected = connected
            self.set_content_width(50)
            self.set_content_height(50)
            self.set_draw_func(self.draw_mark)

        def draw_mark(self, _area, context, width, height):
            # Tailscale's official 26px mark: muted top row, bright middle row,
            # then muted/bright/muted. Disconnected renders every dot muted.
            color = palette["foreground"]
            red, green, blue = hex_rgb(color)
            scale = (min(width, height) - 8) / 26
            offset_x = (width - 26 * scale) / 2
            offset_y = (height - 26 * scale) / 2
            centers_x = (3.8696, 13.0879, 22.1919)
            centers_y = (3.69865, 12.8599, 22.1919)
            radius = 3.07273 * scale
            for row, center_y in enumerate(centers_y):
                for column, center_x in enumerate(centers_x):
                    highlighted = row == 1 or (row == 2 and column == 1)
                    opacity = 1.0 if self.connected and highlighted else 0.2
                    context.set_source_rgba(red, green, blue, opacity)
                    context.arc(
                        offset_x + center_x * scale,
                        offset_y + center_y * scale,
                        radius,
                        0,
                        6.2832,
                    )
                    context.fill()

    class TailscalePanel(Gtk.Application):
        def __init__(self):
            super().__init__(
                application_id="dev.rimeworks.Workbench.TailscalePanel",
                flags=Gio.ApplicationFlags.DEFAULT_FLAGS,
            )
            self.window = None
            self.feedback = None

        def do_startup(self):
            Gtk.Application.do_startup(self)
            provider = Gtk.CssProvider()
            provider.load_from_data(css.encode())
            Gtk.StyleContext.add_provider_for_display(
                Gdk.Display.get_default(),
                provider,
                Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION,
            )

        def do_activate(self):
            if self.window is not None and self.window.get_visible():
                self.window.close()
                return

            self.window = Gtk.ApplicationWindow(application=self)
            self.window.set_title("Tailscale")
            self.window.set_resizable(False)
            self.window.add_css_class("tailscale-window")
            self.window.connect("close-request", self.on_close)

            Gtk4LayerShell.init_for_window(self.window)
            Gtk4LayerShell.set_namespace(self.window, "workbench-tailscale")
            Gtk4LayerShell.set_layer(self.window, Gtk4LayerShell.Layer.OVERLAY)
            Gtk4LayerShell.set_anchor(self.window, Gtk4LayerShell.Edge.TOP, True)
            Gtk4LayerShell.set_anchor(self.window, Gtk4LayerShell.Edge.RIGHT, True)
            Gtk4LayerShell.set_margin(self.window, Gtk4LayerShell.Edge.TOP, 6)
            Gtk4LayerShell.set_margin(self.window, Gtk4LayerShell.Edge.RIGHT, 6)
            Gtk4LayerShell.set_exclusive_zone(self.window, 0)
            Gtk4LayerShell.set_keyboard_mode(self.window, Gtk4LayerShell.KeyboardMode.ON_DEMAND)

            keys = Gtk.EventControllerKey()
            keys.connect("key-pressed", self.on_key_pressed)
            self.window.add_controller(keys)
            self.refresh()
            self.window.present()

        def on_close(self, *_args):
            self.window = None
            GLib.idle_add(self.quit)
            return False

        def on_key_pressed(self, _controller, keyval, _keycode, _state):
            if keyval == Gdk.KEY_Escape:
                self.window.close()
                return True
            return False

        def button(self, icon, tooltip, callback):
            button = Gtk.Button(label=icon)
            button.add_css_class("icon-button")
            button.set_tooltip_text(tooltip)
            button.connect("clicked", callback)
            return button

        def copy(self, value, label):
            if not value:
                return
            result = subprocess.run(
                [WL_COPY],
                input=value,
                check=False,
                text=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            if result.returncode == 0 and self.feedback:
                self.feedback.set_text(f"Copied {label}")
                self.feedback.set_visible(True)
                GLib.timeout_add(1800, self.hide_feedback)

        def hide_feedback(self):
            if self.feedback:
                self.feedback.set_visible(False)
            return False

        def send(self, peer):
            target = clean_dns(peer.get("DNSName")) or str(peer.get("HostName") or ipv4(peer.get("TailscaleIPs")))
            name = display_name(peer)
            if not target:
                return
            subprocess.Popen(
                [sys.executable, str(Path(__file__).resolve()), "send", target, name],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                start_new_session=True,
            )
            self.window.close()

        def refresh(self, *_args):
            status = tailscale_status()
            self.window.set_child(self.build_panel(status))

        def build_panel(self, status):
            connected = bool(status.get("connected"))
            self_node = status.get("self") or {}
            peers = status.get("peers") or []
            own_name = display_name(self_node) if self_node else "Tailscale"
            own_ip = ipv4(self_node.get("TailscaleIPs"))

            panel = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
            panel.set_size_request(420, -1)
            panel.add_css_class("tailscale-panel")

            header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=12)
            header.set_margin_top(3)
            header.set_margin_bottom(3)
            header.append(TailscaleMark(connected))

            heading = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
            heading.set_hexpand(True)
            heading.set_valign(Gtk.Align.CENTER)
            title = Gtk.Label(label=own_name, xalign=0)
            title.add_css_class("panel-title")
            title.set_size_request(-1, 34)
            title.set_valign(Gtk.Align.CENTER)
            heading.append(title)

            if connected:
                state_text = "Connected"
            elif status.get("state") == "NeedsLogin":
                state_text = "Needs login"
            else:
                state_text = str(status.get("state") or "Disconnected")
            meta_text = f"{state_text} · {own_ip}" if own_ip else state_text
            meta = Gtk.Label(label=meta_text, xalign=0)
            meta.add_css_class("panel-meta")
            heading.append(meta)
            header.append(heading)

            if own_ip:
                header.append(self.button("󰆏", "Copy this device's Tailscale IP", lambda _button: self.copy(own_ip, "IP")))
            header.append(self.button("󰑐", "Refresh", self.refresh))
            panel.append(header)

            if status.get("error"):
                error = Gtk.Label(label=status["error"], xalign=0, wrap=True)
                error.add_css_class("panel-meta")
                error.add_css_class("error")
                error.set_margin_top(8)
                panel.append(error)

            panel.append(Gtk.Separator())

            online = sum(bool(peer.get("Online")) for peer in peers)
            section = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
            section_title = Gtk.Label(label="MACHINES", xalign=0)
            section_title.set_hexpand(True)
            section_title.add_css_class("section-title")
            section.append(section_title)
            summary = Gtk.Label(label=f"{online} online · {len(peers) - online} offline", xalign=1)
            summary.add_css_class("panel-meta")
            section.append(summary)
            panel.append(section)

            if not connected:
                empty = Gtk.Label(label="Tailscale is disconnected.", xalign=0)
                empty.add_css_class("panel-meta")
                empty.set_margin_top(14)
                empty.set_margin_bottom(8)
                panel.append(empty)
            elif not peers:
                empty = Gtk.Label(label="No other machines found on this tailnet.", xalign=0)
                empty.add_css_class("panel-meta")
                empty.set_margin_top(14)
                empty.set_margin_bottom(8)
                panel.append(empty)
            else:
                peer_list = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=1)
                for peer in peers:
                    peer_list.append(self.peer_row(peer))
                scroller = Gtk.ScrolledWindow()
                scroller.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
                scroller.set_propagate_natural_height(True)
                scroller.set_max_content_height(470)
                scroller.set_margin_top(7)
                scroller.set_child(peer_list)
                panel.append(scroller)

            self.feedback = Gtk.Label(label="", xalign=0)
            self.feedback.add_css_class("feedback")
            self.feedback.set_visible(False)
            panel.append(self.feedback)
            return panel

        def peer_row(self, peer):
            row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=9)
            row.add_css_class("peer-row")
            online = bool(peer.get("Online"))

            dot = Gtk.Label(label="●")
            dot.add_css_class("online-dot" if online else "offline-dot")
            row.append(dot)

            os_name = str(peer.get("OS") or "").casefold()
            os_icon = Gtk.Label(label=os_icons.get(os_name, "󰇄"))
            os_icon.set_tooltip_text(str(peer.get("OS") or "Device"))
            row.append(os_icon)

            details = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=1)
            details.set_hexpand(True)
            name = display_name(peer)
            name_label = Gtk.Label(label=name, xalign=0, ellipsize=3)
            name_label.add_css_class("peer-name")
            details.append(name_label)

            address = ipv4(peer.get("TailscaleIPs"))
            state = "Online" if online else human_last_seen(peer.get("LastSeen"))
            meta = Gtk.Label(label=f"{address} · {state}" if address else state, xalign=0, ellipsize=3)
            meta.add_css_class("peer-meta")
            details.append(meta)
            row.append(details)

            can_send = bool(peer.get("TaildropTarget")) and not bool(peer.get("NoFileSharingReason"))
            if can_send:
                row.append(self.button("󰒊", f"Send files to {name}", lambda _button, node=peer: self.send(node)))
            if address:
                row.append(self.button("󰆏", f"Copy {name} IP", lambda _button, value=address, label=f"{name} IP": self.copy(value, label)))
            return row

    return TailscalePanel().run([])


def main():
    action = sys.argv[1] if len(sys.argv) > 1 else "status"
    if action == "status":
        waybar_status()
        return 0
    if action == "image":
        waybar_image()
        return 0
    if action == "panel":
        return run_panel()
    if action == "send" and len(sys.argv) == 4:
        return send_files(sys.argv[2], sys.argv[3])
    print(f"Usage: {Path(sys.argv[0]).name} [status|image|panel|send TARGET NAME]", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
