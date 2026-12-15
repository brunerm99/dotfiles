# Local Omarchy configuration

These files mirror selected live files under `~/.config` on the Omarchy laptop.
Copy individual files to the matching locations when applying them elsewhere;
the touchpad name and plugin IDs are machine-specific.

Includes Ghostty tabs and bindings, Hyprland shortcuts and input preferences,
Fish functions, the native-package Neovim setup from the Kraken machine,
Workbench app settings, and customized appearance, clock, menu, and workspace
plugins. Neovim and the GTK 3 overlay follow the active Workbench palette.

## Odell sidebar

The left sidebar and frame come from `machine/kraken` at `88d2d8b`. Hyprland
starts `quickshell/scripts/start-sidebar` once per session. It hides the
Omarchy bar after the sidebar answers an IPC check. Omarchy still handles
the launcher, clipboard, notifications, screen locking, OSD and power profiles.
The sidebar, frame and popouts always use Workbench Light. The display panel’s
dark mode switch controls the rest of the desktop.

- **Super+Shift+Space** hides or restores the sidebar and frame.
- **Super+Shift+C** and **Super+Ctrl+Alt+D** open the calendar. Click the
  globe to add cities. The clock starts with Odell's four saved cities.
- Hover the display icon for brightness, warmth and system dark mode.
  Scroll the icon for hardware brightness, or click it for night light.
- The battery panel shows charge, time remaining and profiles for the current
  power source. The coffee cup shares Omarchy's stay-awake and idle settings.
- The bell shows the tray and recent notifications. Right-click it for Do Not
  Disturb. Notification actions stay on Omarchy's own popups.

For a fresh Odell setup, run these commands from `omarchy/config` with the
Omarchy desktop, Workbench themes, IBM Plex, JetBrainsMono Nerd Font and
`uv` installed. Merge any local Hyprland edits first.

```sh
uv venv --python /usr/bin/python ~/.local/share/workbench-sidebar
uv pip install --python ~/.local/share/workbench-sidebar/bin/python -r ../python-environments/sidebar.txt
cp -a quickshell ~/.config/
cp hypr/{autostart,bindings}.lua ~/.config/hypr/
hyprctl reload
hyprctl configerrors
~/.config/quickshell/scripts/start-sidebar
```

The calendar works without an account. To add events and reminders, keep
private HTTPS iCal addresses or local ICS paths in
`~/.config/workbench/calendars.json` as described in
[`calendar-events.py`](quickshell/scripts/calendar-events.py). Configured feeds
refresh every 15 minutes in the background, with a 10-minute cache when open.
Keep that file out of Git. The spectrum uses the PipeWire output monitor
only while the media panel is open.

To restore the top bar for this session, run `qs kill -p ~/.config/quickshell`
and `omarchy toggle bar off`. The latter clears Omarchy's `bar-off` flag.
Remove the sidebar launch line from `hypr/autostart.lua` to keep it off at login.

## Other local settings

`user-dirs.dirs` keeps the standard user directories lowercase, including
`~/documents`. `codex-desktop/settings.toml` records the matching Codex
projectless-task root; merge its `[desktop]` key into `~/.codex/config.toml`.
`codex/hooks.json` prints a clickable link after Codex CLI calls `view_image`.
In Ghostty, Ctrl+click that `file://` link to open it in the default image viewer.
Copy the `codex` directory to `~/.config/codex`, link `~/.codex/hooks.json` to
`~/.config/codex/hooks.json`, then review and trust the hook with `/hooks` in
Codex CLI. Codex requires this trust step before running user hooks.

The menu clone falls back to the installed AppLibrary QML component when the
shell injects a null application library. This preserves app discovery, hidden
entry filtering, icons, and launching. It requires the installed Omarchy shell.
This is a configuration snapshot, not a standalone installer.

Fish is the login shell and Ghostty's explicit command. Alt+S toggles `sudo` on
the command line. Functions were ported from the Kraken and MacBook dotfiles;
macOS paths were replaced with portable commands. Zellij and its `z` alias are
intentionally absent. Optional app wrappers need their corresponding apps.

Super+U opens the power menu. Super+F1–F12 selects workspaces 11–22; adding Shift
moves the current window there. The bar shows occupied workspaces and the active
workspace even when it is empty. Stacked workspaces with multiple tiles and
window groups have up/down controls below the workspace selector.

Obsidian uses XWayland with a 1.25 device scale: native Wayland on this machine's
1.6 monitor scale renders into only part of the window. Its vault has not been
synced yet, so the Workbench Obsidian snippet is not applied to a vault.

Install the generated Workbench assets with `../install-app-themes.py` before
using the GTK CSS import or the named VS Code theme. GitHub credentials are
provided by `gh auth git-credential`; authenticate with `gh auth login` on a new
machine. Credentials are not included here.

Flameshot must be installed for Super+I. Discord and WhatsApp remain available
without keybindings. X and YouTube launchers were removed from the live machine.

Omafiles is the default for folders and for Super+Shift+F. Super+Alt+Shift+F
opens the focused terminal's current directory in Omafiles. Kraken appears in
the NETWORK sidebar through `omafiles/network.toml`; select it to mount its
filesystem over SFTP using the existing SSH key. GVfs provides local paths for
Omafiles to browse. Select a JPG or PNG on Kraken and press Space for a larger
preview. Omafiles 0.0.9 does not preview HEIC images; open them in imv from
Omafiles instead.

TigerVNC is configured for encrypted access to Kraken over Tailscale. Run
`vnc-kraken`, then authenticate as `marchall` with the Kraken Linux password.
The checked-in certificate is public; private keys and credentials stay off-repo.
Kraken's WayVNC service renders the remote cursor and restarts after each
disconnect so stale remote input state cannot carry into a later session. Its
virtual keyboard matches Odell's US Colemak layout without changing Kraken's
physical keyboard layout.

The pointer size is also applied through GSettings:

```sh
gsettings set org.gnome.desktop.interface cursor-size 18
```

After applying Hyprland files, run `hyprctl reload` and `hyprctl configerrors`.
Reload Ghostty with `omarchy restart terminal`. User shell plugins hot-reload;
use `omarchy restart shell` if needed.
