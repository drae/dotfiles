#!/usr/bin/env bash
# Checks the greeter setup, then makes greetd the login screen from the next boot.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "run with sudo"; exit 1; }
S=/var/lib/noctalia-greeter
fail() { echo "NOT SWITCHED: $*"; exit 1; }

ls -la $S
[[ -x /usr/bin/noctalia-greeter-session ]] || fail "greeter not installed"
grep -q noctalia-greeter-session /etc/greetd/config.toml || fail "greetd not configured"
[[ $(grep -c pam_gnome_keyring /etc/pam.d/greetd) -eq 2 ]] || fail "keyring lines missing"
for f in greeter.toml sync.toml; do
  sudo -u greeter test -r $S/$f || fail "greeter cannot read $f"
done
grep -q 'appearance.palette' $S/sync.toml || fail "colours not synced yet: run 'noctalia msg greeter-sync' first"
wall=$(find $S -maxdepth 1 -name 'wallpaper*' -type f | head -1)
[[ -n $wall ]] || fail "wallpaper not synced yet: run 'noctalia msg greeter-sync' first"
sudo -u greeter test -r "$wall" || fail "greeter cannot read $wall"
grep -qi niri <<<"$(noctalia-greeter sessions)" || fail "Niri session not found"

systemctl disable sddm
systemctl enable greetd || { systemctl enable sddm; fail "could not enable greetd; SDDM restored"; }
link=$(readlink /etc/systemd/system/display-manager.service)
[[ $link == *greetd.service ]] || { systemctl disable greetd; systemctl enable sddm; fail "display-manager is $link; SDDM restored"; }

echo; grep -hiE 'editor_enabled|timeout' /boot/limine.conf /boot/*/limine.conf 2>/dev/null || true
echo; echo "Switched. Save your work and REBOOT (don't just log out)."
