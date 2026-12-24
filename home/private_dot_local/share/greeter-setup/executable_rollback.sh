#!/usr/bin/env bash
# Puts SDDM back as the login screen from the next boot.
[[ $EUID -eq 0 ]] || { echo "run with sudo"; exit 1; }
systemctl disable greetd; systemctl enable sddm
readlink /etc/systemd/system/display-manager.service
echo "Now reboot."
