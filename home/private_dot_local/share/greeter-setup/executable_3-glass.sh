#!/usr/bin/env bash
# Adds a soft blur and tint to the login screen wallpaper. Safe to re-run.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "run with sudo"; exit 1; }
f=/var/lib/noctalia-greeter/greeter.toml
[[ -f $f ]] || { echo "$f not found"; exit 1; }
if grep -q '^\[appearance' "$f"; then echo "already has appearance settings; nothing changed"; exit 0; fi
cp -a "$f" "$f.bak"
cat >> "$f" <<'C'

[appearance.wallpaper]
blur = 0.4
tint = 0.25

[appearance.wallpapers.DP-2]
blur = 0.4
tint = 0.25
C
cat "$f"; echo; echo "Done. Shows at the next login."
