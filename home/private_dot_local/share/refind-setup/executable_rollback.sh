#!/usr/bin/env bash
# Takes rEFInd away again: systemd-boot is the boot menu from the next boot.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "run with sudo"; exit 1; }
export LC_ALL=C

esp=$(bootctl --print-esp-path)
[[ -f $esp/EFI/systemd/systemd-bootx64.efi ]] || { echo "systemd-boot is missing from $esp; nothing changed"; exit 1; }
loader=$esp/loader/loader.conf
[[ ! -e $loader.refind-orig ]] || mv -f "$loader.refind-orig" "$loader"
for num in $(efibootmgr | sed -nE 's/^Boot([0-9A-Fa-f]{4})\*? rEFInd(\t.*)?$/\1/p'); do
  efibootmgr --quiet --delete-bootnum --bootnum "$num"
done
if [[ -e $esp/EFI/refind/.refind-setup ]]; then
  if command -v sbctl >/dev/null; then sbctl remove-file "$esp/EFI/refind/refind_x64.efi" 2>/dev/null || true; fi
  rm -rf "$esp/EFI/refind"
fi

efibootmgr
echo; echo "Done. The refind package is still installed (pacman -Rs refind)."
