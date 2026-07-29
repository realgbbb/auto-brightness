#!/usr/bin/env bash
# Installer for the auto-brightness daemon. No sudo required: scripts go in your
# user bin and the service runs as a user unit (brightness is set via logind, and
# external-monitor control via ddcutil uses your session's i2c ACL).
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
bindir="$HOME/.local/bin"
unitdir="$HOME/.config/systemd/user"

echo "Installing scripts to $bindir"
mkdir -p "$bindir" "$unitdir"
install -m755 "$here/bin/auto-brightness"        "$bindir/"
install -m755 "$here/bin/auto-brightness-scroll" "$bindir/"
install -m755 "$here/bin/auto-brightness-status" "$bindir/"

echo "Installing user service to $unitdir"
install -m644 "$here/systemd/auto-brightness.service" "$unitdir/"

echo "Enabling + starting the service"
systemctl --user daemon-reload
systemctl --user enable --now auto-brightness.service

cat <<'EOF'

Done. Check it with:
    systemctl --user status auto-brightness
    ABDEBUG=1 ~/.local/bin/auto-brightness      # run in foreground with debug logs

Optional — add the waybar module. Put "custom/senslight" in your modules list and
this block in ~/.config/waybar/config.jsonc, then `omarchy restart waybar`:

  "custom/senslight": {
    "exec": "~/.local/bin/auto-brightness-status",
    "return-type": "json",
    "interval": 2,
    "format": "{}",
    "on-scroll-up": "~/.local/bin/auto-brightness-scroll up",
    "on-scroll-down": "~/.local/bin/auto-brightness-scroll down"
  },

Requirements: an ambient light sensor exposed under /sys/bus/iio (IIO "als"),
brightnessctl, and (for external monitors) ddcutil with i2c-dev loaded. Tune the
CURVE constants at the top of ~/.local/bin/auto-brightness, then restart the service.
EOF
