# dotfiles

- Hyprland, Hyprlock, Hyprpaper, HyprEmoji
- Waybar
- Ghostty
- VS Code user settings and keybindings
- Vim
- Fish shell
- Zellij
- Basic Bash, profile, and Git config

Kraken uses the shared Workbench light/dark palettes, IBM Plex Serif for UI and
prose, and IBM Plex Mono for code and terminals. Install those font families,
then run `python3 apply-appearance.py` to link theme assets and merge desktop,
ChatGPT/Codex, and Obsidian preferences. Existing preferences are backed up;
unrelated ChatGPT settings and Obsidian snippets are preserved. Ghostty and
Neovim follow terminal/system light/dark appearance, and ChatGPT follows the
system using the profile in `config/workbench/chatgpt.json`.

After installing new fonts, fully reopen Ghostty and ChatGPT: a configuration
reload can leave an older process using its cached font catalog. To open a fresh
Ghostty without closing existing terminal jobs, run
`ghostty --gtk-single-instance=false`. Existing windows keep running separately.

The Workbench terminal/Neovim assets come from `machine/macbook`; the GTK and
VS Code assets come from `omarchy`. The GTK overlays are available in
`config/gtk-3.0/workbench/` for manual selection. VS Code selects the matching
Workbench theme automatically; its editor and terminal use IBM Plex Mono.

Waybar uses IBM Plex Mono. Its rightmost sun/moon button switches the system
between light and dark mode, including ChatGPT, Ghostty/Neovim, GTK apps and
Waybar and Wofi's matching Workbench palettes. The selected mode persists through login.
The same control is available as `~/.config/waybar/scripts/appearance.py toggle`.

The bell beside Waybar's clock opens SwayNotificationCenter. Closing or swiping
away a popup only hides the popup; the notification stays in the center until
it is dismissed there. The bell button in the center toggles Do Not Disturb and
changes to a crossed-out bell while it is active. On Arch, switch from Dunst
with `sudo pacman -S swaync`, then run
`systemctl --user mask --now dunst.service` and
`systemctl --user enable --now swaync.service`.

SwayNC does not expose separate popup-hide and history-dismiss behavior in its
configuration, so `config/swaync/build-retain-popup-history.sh` builds the small
version-pinned patch in Docker and installs `~/.local/bin/swaync-workbench`.
Rebuild it after a SwayNC package upgrade; the script refuses unexpected source
versions.

Install `gnome-themes-extra` and `xsettingsd` on Arch before applying appearance.
GTK 3's built-in Adwaita theme does not provide the separate `Adwaita-dark` theme
name: without that package, GTK/Electron can fall back to light despite the dark
portal preference. Kraken has the Adwaita theme assets in `~/.local/share/themes`
and Xsettings binaries in `~/.local/bin`, installed from signature-verified Arch
packages. The installer checks these dependencies and enables the
`workbench-xsettings.service` user service. Hyprland's `workbench/session-start`
refreshes the display environment and synchronizes the settings at login.
The switch updates GTK 3/4 preferences, GSettings, and Xsettings together; Wofi
loads its explicit Workbench stylesheet when opened.

Claude Code uses the Workbench palettes through the custom themes in
`apps/claude/themes/`; `apply-appearance.py` links them into `~/.claude/themes/`
and the light/dark switch selects the matching one in `~/.claude/settings.json`.
The Claude desktop app has no theme file: set its fonts once in Settings → Claude
Code → Appearance (Interface font: System, Code font: IBM Plex Mono) and Settings
→ Appearance (Chat font: System). See `apps/claude/README.md`.
