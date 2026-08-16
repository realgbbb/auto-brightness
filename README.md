# auto-brightness

A small, **deterministic** ambient-light backlight daemon for Linux laptops running
Hyprland (built on [Omarchy](https://omarchy.org/), but not tied to it). It reads the
laptop's ambient light sensor (ALS) and drives:

- **Screen brightness** on a fixed light→brightness curve (no learning — same light in,
  same brightness out, always),
- **Keyboard backlight** Apple-style: off in a normally-lit room, ramping up as it gets
  darker, and only lit while you're actually using the *built-in* keyboard/touchpad,
- **External monitors** over **DDC/CI** (`ddcutil`), with their own separate curve.

It runs as a user service, needs **no `sudo`** (brightness via logind, i2c via your
session ACL), and every knob is a constant at the top of the script.

## Why not `wluma` / others?

Most adaptive-brightness tools *learn* from your manual corrections. This one deliberately
doesn't: brightness is a pure function of measured lux, so it's predictable and never
"drifts." Your manual nudges are kept as a bounded **offset** on top of the curve, not as
training data.

## Features

- **Zero-learning curve** — `brightness% = A·log10(lux) + B`, clamped, EMA-smoothed with a
  deadband so it eases instead of flickering.
- **Manual override = persistent offset.** Nudge the brightness (keys or waybar scroll) and
  the daemon folds the difference into an offset it keeps honoring while still tracking
  light. Offsets are **persisted per display, keyed by EDID** (macOS-style), so they
  survive restarts and returning to the same monitor.
- **Apple-style keyboard backlight** with hysteresis, an idle/usage gate (only lights while
  the *built-in* keyboard or touchpad is in use — external keyboards leave it dark), and
  instant-on (a keypress lights it immediately, no poll delay).
- **External monitor control via DDC/CI** with a **separate curve** (a dim 4K IPS panel
  needs different numbers than a bright laptop OLED), coarse + rate-limited writes (DDC/CI
  is slow), and a **lid-closed guard** — since the sensor is lid-mounted, a closed lid holds
  the external at a sane default instead of following a bogus ~0 lux reading.
- **Waybar module** showing the brightness icon, with a rich tooltip (screen %, live lux
  with a human label, external %, keyboard level, active manual offset, and warnings).
  Scroll over the icon to nudge whichever display you're looking at.

## Install

```sh
git clone https://github.com/realgbbb/auto-brightness ~/auto-brightness
~/auto-brightness/install.sh
```

Then add the waybar snippet the installer prints (optional).

## Requirements

- An ambient light sensor exposed under `/sys/bus/iio/devices` as an IIO `als` device.
  On recent Intel laptops this is the ISH sensor (may need the ISH firmware + a cold boot).
- [`brightnessctl`](https://github.com/Hummer12007/brightnessctl) built with logind support.
- For external monitors: [`ddcutil`](https://www.ddcutil.com/) and the `i2c-dev` module
  loaded (`modprobe i2c-dev`). DDC/CI must be enabled on the monitor (and Dynamic Contrast
  turned **off**, or it may block brightness control).
- Membership in the `input` group to read the built-in keyboard/touchpad for the keyboard
  usage-gate (falls back to pure-ambient if unavailable).

## Tuning

All constants live at the top of `bin/auto-brightness`:

| Constant | Meaning |
| --- | --- |
| `A`, `B`, `MIN_PCT`, `MAX_PCT` | internal screen curve + clamps |
| `EXT_A`, `EXT_B`, `EXT_MIN`, `EXT_MAX` | separate external-monitor curve + clamps |
| `EXT_DEFAULT_PCT` | external brightness when the lid is closed |
| `KBD_LUX3/2/1`, `KBD_HYST` | keyboard backlight thresholds + anti-flicker band |
| `KBD_ACTIVE_SECS` | how long the keyboard stays lit after the last built-in input |
| `POLL`, `EMA`, `DEADBAND_RAW` | responsiveness / smoothing |

After editing: `systemctl --user restart auto-brightness`.
Debug with `ABDEBUG=1 ~/.local/bin/auto-brightness` (foreground, verbose).

## How it fits together

- `bin/auto-brightness` — the daemon (the only long-running piece).
- `bin/auto-brightness-status` — status readout: reads state the daemon publishes to
  `~/.cache/auto-brightness.state` (never calls `ddcutil` itself, to stay off the i2c bus).
  Two output modes:
  - no arguments — the waybar `{"text","tooltip","class"}` shape.
  - `--json` — the same readings as discrete fields (`screen`, `lux`, `lux_label`, `kbd`,
    `int_offset`, `ext_offset`, …), for bars that draw their own layout rather than
    consuming a prose tooltip.
- `bin/auto-brightness-scroll` — waybar scroll handler; nudges the external monitor (or the
  internal panel when none is attached) and persists the per-EDID offset.

Hardware note: developed on an ASUS OLED laptop + a Lenovo L28u-30 over USB-C→hub→HDMI.
Device names, backlight paths, and the keyboard LED name are constants you may need to
adjust for other hardware.

## License

MIT — see [LICENSE](LICENSE).
