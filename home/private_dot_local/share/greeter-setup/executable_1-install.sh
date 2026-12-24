#!/usr/bin/env bash
# Installs and configures greetd + noctalia-greeter. Does NOT switch to it.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "run with sudo"; exit 1; }
LOGIN_USER=${SUDO_USER:?run with sudo from your normal account}

pacman -S --needed greetd noctalia-greeter
id greeter >/dev/null 2>&1 || systemd-sysusers greetd.conf
id greeter >/dev/null

# Unlock the GNOME keyring at login, as /etc/pam.d/sddm does.
pam=/etc/pam.d/greetd
if ! grep -q pam_gnome_keyring "$pam"; then
  cp -a "$pam" "$pam.orig"
  sed -i -E \
    -e '/^auth[[:space:]]+include[[:space:]]/a -auth      optional     pam_gnome_keyring.so' \
    -e '/^session[[:space:]]+include[[:space:]]/a -session   optional     pam_gnome_keyring.so auto_start' "$pam"
fi
[[ $(grep -c pam_gnome_keyring "$pam") -eq 2 ]] || { echo "PAM edit failed; see $pam.orig"; exit 1; }

conf=/etc/greetd/config.toml
[[ -e $conf.orig ]] || cp -a "$conf" "$conf.orig"
cat > "$conf" <<'C'
[terminal]
vt = 1

[default_session]
command = "/usr/bin/noctalia-greeter-session"
user = "greeter"
C

systemd-tmpfiles --create noctalia-greeter.conf
noctalia-greeter-apply-appearance --setup-system

# Colours and wallpaper are left out on purpose: they come from Sync.
cat > /var/lib/noctalia-greeter/greeter.toml <<C
[session]
default = "Niri"

[user]
default = "$LOGIN_USER"

[keyboard]
layout = "gb"
numlock = true

[cursor]
theme = "capitaine-cursors"
size = 24

[output]
refresh_rate = 144
C

echo; cat "$pam"; echo; ls -la /var/lib/noctalia-greeter
echo; echo "Step 1 done. SDDM is still your login screen."
