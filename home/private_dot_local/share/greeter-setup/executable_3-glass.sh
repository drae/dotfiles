#!/usr/bin/env bash
# Sets the blur and tint of the login screen wallpaper, matching [lockscreen] in
# noctalia/config.toml. Safe to re-run: 3-glass.sh [blur] [tint], each 0.0-1.0.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "run with sudo"; exit 1; }
f=${GREETER_TOML:-/var/lib/noctalia-greeter/greeter.toml}
blur=${1:-0.85} tint=${2:-0.2}
for v in "$blur" "$tint"; do
  [[ $v =~ ^(0(\.[0-9]+)?|1(\.0+)?)$ ]] || { echo "not between 0.0 and 1.0: $v"; exit 1; }
done
[[ -f $f ]] || { echo "$f not found"; exit 1; }

# A monitor entry without a wallpaper path hides the wallpaper, so only add one if Sync has it.
has=0; grep -qs '^\[appearance\.wallpapers\.DP-2\]' "${f%/*}/sync.toml" && has=1

new=$(mktemp); trap 'rm -f "$new"' EXIT
# Replace blur/tint in the two wallpaper tables, keep everything else, add missing tables.
awk -v has="$has" -v blur="$blur" -v tint="$tint" '
  function put(h) { print h; print "blur = " blur; print "tint = " tint }
  /^\[/ {
    ours = ($0 ~ /^\[appearance\.wallpaper\]/ || $0 ~ /^\[appearance\.wallpapers\.DP-2\]/)
    if ($0 ~ /^\[appearance\.wallpaper\]/) a = 1
    if ($0 ~ /^\[appearance\.wallpapers\.DP-2\]/) b = 1
    if (ours) { put($0); next }
  }
  ours && /^[[:space:]]*(blur|tint)[[:space:]]*=/ { next }
  { print }
  END {
    if (!a) { print ""; put("[appearance.wallpaper]") }
    if (!b && has) { print ""; put("[appearance.wallpapers.DP-2]") }
  }' "$f" > "$new"

cp -a "$f" "$f.bak"
cat "$new" > "$f" # keeps the owner and mode
cat "$f"; echo; echo "Done. Shows at the next login."
