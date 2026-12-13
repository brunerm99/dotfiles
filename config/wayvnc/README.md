# Kraken remote desktop

WayVNC shares the current Hyprland desktop through Tailscale.

## Connect

1. Connect the client machine to the same tailnet.
2. Open TigerVNC Viewer and connect to `100.80.142.87::5900`.
3. Use username `marchall` and the Linux login password for Kraken.

TLS authentication uses a local self-signed certificate. Verify its SHA-256
fingerprint on Kraken when first connecting:

```sh
openssl x509 -in ~/.local/share/wayvnc/tls-cert.pem -noout -fingerprint -sha256
```

TigerVNC supports the required TLS username/password authentication on Linux,
macOS, and Windows. The built-in macOS Screen Sharing client is not configured
for this authentication mode.

## Availability

The server starts automatically for this user's account and refreshes its
Wayland environment at Hyprland login. Connections require no local approval.
Kraken must be awake with a running Hyprland session. This does not provide
access to SDDM before the first desktop login after a reboot or after logging
out. Lock-screen and powered-off-monitor behavior should be checked from the
client before relying on access while away.

The listener binds only to `100.80.142.87:5900`, not the LAN or public interfaces.
TLS and PAM authentication are required; legacy DES and unauthenticated access
are disabled. Private TLS material lives outside the dotfiles repository in
`~/.local/share/wayvnc/`.

## Manage

```sh
systemctl --user status wayvnc-tailnet.service
journalctl --user -u wayvnc-tailnet.service
systemctl --user disable --now wayvnc-tailnet.service
```

Source configuration: `~/.dotfiles/config/wayvnc/config` and
`~/.dotfiles/config/systemd/user/wayvnc-tailnet.service`.
The Workbench session-start script refreshes the service after the display
environment changes. RustDesk remains inactive.
