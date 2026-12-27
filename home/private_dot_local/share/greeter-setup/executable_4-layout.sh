#!/usr/bin/env bash
# Makes the login screen's clock and font follow the lock screen: large time over
# the date, above the login box, in white Montserrat. Safe to re-run; do so after
# changing the theme and syncing, because the colours are copied from sync.toml.
# Greeter limits (1.7.3): one font for everything, the login box cannot move, the
# clock is cut off with "..." beyond 540 px wide, and font_family is ignored
# unless a complete palette is in the same file.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "run with sudo"; exit 1; }
f=${GREETER_TOML:-/var/lib/noctalia-greeter/greeter.toml}
fonts=${FONT_DEST:-/usr/local/share/fonts/montserrat}
src=${FONT_SRC:-$(getent passwd "${SUDO_USER:?run with sudo from your normal account}" | cut -d: -f6)/.local/share/fonts/rainmeter}
sync=${f%/*}/sync.toml
[[ -f $f ]] || { echo "$f not found"; exit 1; }
[[ -f $sync ]] || { echo "$sync not found: run 'noctalia msg greeter-sync' first"; exit 1; }

# The greeter user cannot read fonts in your home folder.
install -d -m 755 "$fonts"
install -m 644 "$src/Montserrat-Light.otf" "$src/Montserrat-UltraLight.otf" "$fonts/"
fc-cache "$fonts"

new=$(mktemp); trap 'rm -f "$new"' EXIT
python3 -I - "$f" "$sync" > "$new" <<'P'
import re, sys, tomllib
KEYS = """primary on_primary secondary on_secondary tertiary on_tertiary error on_error
surface on_surface surface_variant on_surface_variant outline shadow hover on_hover""".split()
def look(path):
    return tomllib.load(open(path, "rb")).get("appearance", {})
def has_path(look):
    return "path" in look.get("wallpapers", {}).get("DP-2", {})
palette = look(sys.argv[2]).get("palette", {})
# A monitor entry without a wallpaper path hides the wallpaper; drop it in that case.
drop = None if has_path(look(sys.argv[1])) or has_path(look(sys.argv[2])) else "appearance.wallpapers.DP-2"
missing = [k for k in KEYS if not re.fullmatch(r"#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?", str(palette.get(k)))]
if missing:
    sys.exit(f"sync.toml has no usable colour for: {', '.join(missing)}; nothing changed")
palette |= {"on_surface": "#ffffff", "on_surface_variant": "#ffffff"}  # clock and date
want = {
    "appearance": {"scheme": '"Synced"', "font_family": '"Montserrat Light"',
                   "corner_radius_scale": "0.0", "hide_logo": "true",
                   "scheme_selector_position": '"hidden"'},
    "appearance.palette": {k: f'"{palette[k]}"' for k in KEYS},
    "clock": {"enabled": "true", "position": '"above-panel"',
              "time_format": '"{:%H:%M}"', "date_format": '"{:%A, %d %B}"',
              "time_font_size": "180", "date_font_size": "38"},
}
out, table, seen = [], None, set()
for line in open(sys.argv[1]).read().splitlines():
    head = re.match(r"\s*\[([^\[\]]+)\]", line)
    if head:
        table = head[1].strip()
        if table == drop:
            continue
        out.append(line)
        if table in want:
            seen.add(table)
            out += [f"{k} = {v}" for k, v in want[table].items()]
        continue
    if table == drop:
        continue
    key = re.match(r"\s*([\w-]+)\s*=", line)
    if key and key[1] in want.get(table, {}):
        continue
    out.append(line)
for table in [t for t in want if t not in seen]:
    out += ["", f"[{table}]"] + [f"{k} = {v}" for k, v in want[table].items()]
text = "\n".join(out) + "\n"
tomllib.loads(text)  # refuse to write a broken file
sys.stdout.write(text)
P

cp -a "$f" "$f.bak-layout"
cat "$new" > "$f" # keeps the owner and mode
cat "$f"; echo; echo "Done. Shows at the next login."
