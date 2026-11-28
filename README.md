# Xeneon Edge Dashboard

A touch-first control center for the **Corsair Xeneon Edge** (2560×720, 14.5" touchscreen) on
**Hyprland**, built with [Quickshell](https://quickshell.org). It runs alongside the
[Caelestia](https://github.com/caelestia-dots/caelestia) desktop and uses the **Catppuccin Mocha**
palette with **Material 3 (Expressive)** components.

![Dashboard on the Xeneon Edge](docs/screenshot.png)

## Features

**System (left)**
- CPU and GPU load gauges with temperature chips (orange from 75 °C, red from 85 °C) and VRAM
- RAM (with the top 3 programs), disk usage on `/` with live read/write and NVMe temperature
- Network strip: live ↓/↑ rates and a smoothed 3-minute activity sparkline
- **Process sheet** (tap CPU or RAM): grouped by program, sort by memory / CPU / name,
  expand a group to end a single process (always confirmed, SIGTERM)
- **Game mode**: while a game window (`steam_app_*`, `gamescope`) is focused, the column turns
  into a GPU view: load, edge/junction/memory temps, power vs. limit, clocks, VRAM, fan, CPU

**Media (centre)**
- Spinning CD cover art (freezes when paused), ambient circular audio visualizer
- Title and **all artists including features** (via a small Spicetify extension, see below)
- M3 wavy progress bar (flat when paused), tap/drag to seek
- Shuffle, previous, play/pause, next, repeat; tap the player chip to switch MPRIS players
- **Per-app volume mixer** (one row per app, tap the icon to mute)
- Clock, date and weather pill (Open-Meteo, no account needed)

**Philips Hue (right)**
- One room: on/off toggle, scenes with their real colours, one slider per light filled with
  the bulb's actual colour (tap the icon to switch a light)
- **Hard-scoped to an allowlist**: only the lights you pick in setup can ever be controlled.
  Lights are matched by hardware ID, not name; scenes that touch any other light are hidden or
  disabled, and every write is checked and logged if rejected. Useful with a shared bridge.
- Log out / restart / shut down buttons: tap once to arm (lights up), tap again within 3 s

All Hue traffic stays on your local network (bridge API, no cloud).

## Requirements

- Hyprland (Lua config) and Quickshell (`quickshell-git`)
- [Caelestia shell](https://github.com/caelestia-dots/caelestia): its native `CavaProvider` drives
  the visualizer, and the backdrop uses Caelestia's current wallpaper
- Python 3 (standard library only); stats come straight from `/proc` and `/sys`
- Fonts: Rubik, Material Symbols Rounded, JetBrainsMono Nerd Font
- An AMD GPU for the GPU stats (reads `amdgpu` sysfs/hwmon)
- Optional: a Philips Hue bridge, Spotify with [Spicetify](https://spicetify.app)

## Install

```sh
git clone <this repo> ~/.config/quickshell/edge
cd ~/.config/quickshell/edge

# Weather location
cp config.example.json config.json     # then edit city / latitude / longitude

# Philips Hue (optional): pair with the bridge and pick YOUR lights
python3 scripts/hue-setup.py

# Run
qs -c edge -n -d
```

The dashboard puts itself on the screen whose model contains "XENEON" (falls back to `DP-1`).

### Hyprland

See [`extras/hyprland/edge.lua`](extras/hyprland/edge.lua): bind the touchscreen to the Edge's
port and start the dashboard with the session. On Caelestia, also disable Caelestia's shell on
the Edge so its invisible drawer layer doesn't swallow touches:

```json
// ~/.config/caelestia/monitors/DP-1/shell.json
{ "enabled": false }
```

### Spotify: featured artists

Spotify's MPRIS interface only reports the first artist. The Spicetify extension in
[`extras/spicetify/edge-nowplaying.js`](extras/spicetify/edge-nowplaying.js) sends the full list
to the dashboard (`http://127.0.0.1:47836`, local only):

```sh
cp extras/spicetify/edge-nowplaying.js ~/.config/spicetify/Extensions/
spicetify config extensions edge-nowplaying.js
spicetify apply
```

Other players use their own MPRIS artist list plus anything in "(feat. …)" in the title.

## Configuration

| What | Where |
|---|---|
| Colours, sizes, motion, reduced motion | `components/Theme.qml` |
| Weather location | `config.json` |
| Hue bridge, key, allowed lights | `hue.json` (created by `scripts/hue-setup.py`) |
| Which windows count as games | `modules/StatsColumn.qml` (`gameMode`) |

`hue.json` and `config.json` are git-ignored. **Never commit `hue.json`**: its key gives control
of your Hue bridge to anyone on your network.

## Layout

```
components/   reusable M3 controls (slider, switch, chips, wavy progress, CD disc, ...)
modules/      the three columns, sheets, visualizer, clock pill
services/     data: system stats, processes, Hue, weather, now-playing artists
scripts/      readers (stats.sh, procs.py), artist receiver (nowplaying.py), Hue pairing
extras/       Hyprland snippet and the Spicetify extension
```

## License

[MIT](LICENSE)
