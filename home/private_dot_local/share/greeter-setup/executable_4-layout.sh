#!/usr/bin/env bash
# Makes the login screen's clock and font follow the lock screen: large time over
# the date, top centre, Montserrat. Safe to re-run.
# The greeter has one font for everything and cannot move the login box.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "run with sudo"; exit 1; }
f=${GREETER_TOML:-/var/lib/noctalia-greeter/greeter.toml}
fonts=${FONT_DEST:-/usr/local/share/fonts/montserrat}
src=${FONT_SRC:-$(getent passwd "${SUDO_USER:?run with sudo from your normal account}" | cut -d: -f6)/.local/share/fonts/rainmeter}
[[ -f $f ]] || { echo "$f not found"; exit 1; }

# The greeter user cannot read fonts in your home folder.
install -d -m 755 "$fonts"
install -m 644 "$src/Montserrat-Light.otf" "$src/Montserrat-UltraLight.otf" "$fonts/"
fc-cache "$fonts"

new=$(mktemp); trap 'rm -f "$new"' EXIT
python3 -I - "$f" > "$new" <<'P'
import re, sys, tomllib
want = {
    "appearance": {"font_family": '"Montserrat Light"'},
    "clock": {"enabled": "true", "position": '"top-center"',
              "time_format": '"{:%H:%M}"', "date_format": '"{:%A, %d %B}"',
              "time_font_size": "220", "date_font_size": "40"},
}
out, table, seen = [], None, set()
for line in open(sys.argv[1]).read().splitlines():
    head = re.match(r"\s*\[([^\[\]]+)\]", line)
    if head:
        table = head[1].strip()
        out.append(line)
        if table in want:
            seen.add(table)
            out += [f"{k} = {v}" for k, v in want[table].items()]
        continue
    key = re.match(r"\s*([\w-]+)\s*=", line)
    if key and key[1] in want.get(table, {}):
        continue
    out.append(line)
for table in want.keys() - seen:
    out += ["", f"[{table}]"] + [f"{k} = {v}" for k, v in want[table].items()]
text = "\n".join(out) + "\n"
tomllib.loads(text)  # refuse to write a broken file
sys.stdout.write(text)
P

cp -a "$f" "$f.bak-layout"
cat "$new" > "$f" # keeps the owner and mode
cat "$f"; echo; echo "Done. Shows at the next login."
