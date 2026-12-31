#!/usr/bin/env bash
# Copyright (c) 2026 Paul Owen
# SPDX-License-Identifier: BSD-3-Clause
# First run only: DMS keeps widget positions, dock pins, the wallpaper and which plugins are on as
# state, outside config.d. This fills those in for a 2560x1440 screen. Quit DMS first (`dms kill`).
set -euo pipefail

if pgrep -x dms >/dev/null; then
  echo "DMS is running and would overwrite this: run 'dms kill' first." >&2
  exit 1
fi

exec python3 - <<'PY'
import json
import os
import shutil
from pathlib import Path

home = Path.home()
config = Path(os.environ.get("XDG_CONFIG_HOME") or home / ".config") / "dms"
state = Path(os.environ.get("XDG_STATE_HOME") or home / ".local/state") / "dms"
W, H, TILE = 2560, 1440, 62


def update(path, change):
    data = {}
    if path.exists():
        data = json.loads(path.read_text() or "{}")
        shutil.copy2(path, path.with_name(path.name + ".before-seed"))
    change(data)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=2) + "\n")
    print("wrote", path)


def tile(cx, cy):
    """A tile centred on cx,cy, stored as fractions from the bottom right corner."""
    return {"_synced": {"anchorX": "end", "x": (W - cx - TILE / 2) / W, "width": TILE,
                        "anchorY": "end", "y": (H - cy - TILE / 2) / H, "height": TILE}}


positions = {"dw_clock": {"_synced": {"x": 8 / W, "y": 72 / H, "width": 540, "height": 100}}}
for n, stat in enumerate(("gpu", "cpu", "ram", "coolant", "gpu_temp", "cpu_temp")):
    positions[f"dw_sq_{stat}"] = tile(2136 + 75 * n, 1391)
for n, stat in enumerate(("cpu_power", "gpu_power", "pump_power"), 1):
    positions[f"dw_sq_{stat}"] = tile(2511, 1391 - 75 * n)

# Lock screen: the clock and date centred above the password box.
for widget, cy, width, height in (("lock_clock", 330, 920, 220), ("lock_date", 500, 920, 48)):
    positions[widget] = {"_synced": {"anchorX": "center", "x": 0, "width": width,
                                     "y": (cy - height / 2) / H, "height": height}}


def session(data):
    data.setdefault("desktopWidgetInstancePositions", {}).update(positions)
    data["dockPins"] = {"dock": ["firefox", "com.mitchellh.ghostty", "org.gnome.Nautilus", "discord", "steam"]}
    data["wallpaperPath"] = str(home / ".local/share/backgrounds/vladstudio_merry_xmas_moon_wallpaper.jpg")
    data["wallpaperFolders"] = [str(home / "OneDrive/Pictures/Backgrounds")]


def plugins(data):
    data.setdefault("hassButton", {})["enabled"] = True


update(state / "session.json", session)
update(config / "plugin_settings.json", plugins)
PY
