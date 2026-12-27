#!/usr/bin/env bash
# Makes rEFInd the default boot menu, and hides systemd-boot's (hold Space to see it).
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "run with sudo"; exit 1; }
export LC_ALL=C
fail() { echo "NOT SWITCHED: $*"; exit 1; }

esp=$(bootctl --print-esp-path)
loader=$esp/loader/loader.conf
boot=$(efibootmgr)
num=$(sed -nE 's/^Boot([0-9A-Fa-f]{4})\*? rEFInd(\t.*)?$/\1/p' <<<"$boot" | head -n1)
[[ -n $num ]] || fail "no rEFInd boot entry: run 1-install.sh first"
# Only switch to something that has been seen to work.
if [[ ! -e $esp/EFI/refind/.switched ]]; then
  grep -qix "BootCurrent: $num" <<<"$boot" ||
    fail "this boot didn't come from rEFInd: run 1-install.sh, restart, choose CachyOS, then run this"
fi

order=$(sed -n 's/^BootOrder: //p' <<<"$boot")
rest=$(tr ',' '\n' <<<"$order" | grep -vix "$num" | paste -sd, || true)
efibootmgr --quiet --bootorder "$num${rest:+,$rest}"
touch "$esp/EFI/refind/.switched"

if grep -qE '^default[[:space:]]+(@saved|auto-windows)' "$loader" 2>/dev/null; then
  echo "systemd-boot may default to Windows (see $loader), so its menu is left showing."
else
  [[ -e $loader.refind-orig ]] || { touch "$loader"; cp "$loader" "$loader.refind-orig"; }
  sed -i '/^timeout[[:space:]]/d' "$loader"
  [[ -z $(tail -c1 "$loader") ]] || echo >> "$loader"
  echo "timeout 0" >> "$loader"
fi

echo; efibootmgr; echo; cat "$loader" 2>/dev/null || true
echo; echo "Switched. rEFInd shows from the next boot; rollback.sh undoes it."
