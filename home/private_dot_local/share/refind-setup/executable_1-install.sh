#!/usr/bin/env bash
# Puts rEFInd (glow theme) in front of systemd-boot and tries it for ONE boot.
# Does NOT make it the default. Safe to re-run: do so after a refind package update.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "run with sudo"; exit 1; }
export LC_ALL=C
fail() { echo "STOPPED: $*"; exit 1; }

theme_repo=https://github.com/antsif-a/glow
theme_rev=c8a9dc668ed5c8506d42ef02c42343cdbf614666
# glow has no CachyOS icon; this one is from the icon set glow's own come from.
icon_url=https://raw.githubusercontent.com/bobafetthotmail/refind-theme-regular/ed76f1e6d1bfe790ea7333fe5886fa7af126475d/icons/384-144/os_cachyos.png
icon_sha=6fa8f7ca7ff50c43f86c0145a72fe77005c0a965c2b39276577a84ec35862f1d
label="rEFInd"

# Checks first: nothing is changed until they all pass.
[[ -d /sys/firmware/efi/efivars ]] || fail "not booted in UEFI mode"
command -v git >/dev/null || fail "git not installed"
esp=$(bootctl --print-esp-path) || fail "no EFI partition found"
[[ -f $esp/EFI/systemd/systemd-bootx64.efi ]] || fail "systemd-boot is not on $esp"
grep -q 'Product:.*systemd-boot' <<<"$(bootctl status 2>/dev/null)" ||
  fail "this machine wasn't started by systemd-boot (see: bootctl status)"
part=$(findmnt -t vfat -no SOURCE "$esp") || fail "$esp is not a mounted FAT partition"
partnum=$(<"/sys/class/block/${part##*/}/partition")
disk=$(lsblk -dno PKNAME "$part")
[[ -n $disk && -n $partnum ]] || fail "could not work out the disk of $part"
dir=$esp/EFI/refind
[[ ! -e $dir || -e $dir/.refind-setup ]] || fail "$dir exists but wasn't made by this script"
secure_boot=$(od -An -tu1 -j4 -N1 /sys/firmware/efi/efivars/SecureBoot-* 2>/dev/null | tr -d ' ' || true)
if [[ $secure_boot == 1 ]]; then
  command -v sbctl >/dev/null || fail "Secure Boot is on and sbctl isn't set up, so rEFInd couldn't be signed"
fi

pacman -S --needed refind efibootmgr

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
git init -q "$tmp"
git -C "$tmp" fetch -q --depth 1 "$theme_repo" "$theme_rev"
git -C "$tmp" checkout -q FETCH_HEAD
curl -fsSL -o "$tmp/icons/os_cachyos.png" "$icon_url"
sha256sum --quiet -c <<<"$icon_sha  $tmp/icons/os_cachyos.png" || fail "the CachyOS icon isn't the expected file"

mkdir -p "$dir"
touch "$dir/.refind-setup"
cp /usr/share/refind/refind_x64.efi "$dir/"
rm -rf "$dir/icons" "$dir/themes"
cp -R /usr/share/refind/icons "$dir/icons"
# The folder must be called glow: theme.conf has that path written into it.
mkdir -p "$dir/themes/glow"
cp -R "$tmp"/{icons,fonts,background.png,theme.conf,LICENSE} "$dir/themes/glow/"

cat > "$dir/refind.conf" <<'C'
# Written by refind-setup/1-install.sh, which overwrites it.
timeout 10
use_nvram false

# CachyOS is started through systemd-boot, which keeps its own kernel list.
# Windows is found by itself, on any internal disk.
scanfor manual,internal
scan_all_linux_kernels false
dont_scan_dirs +,EFI/systemd,EFI/BOOT,EFI/Linux

include themes/glow/theme.conf

menuentry "CachyOS" {
    icon /EFI/refind/themes/glow/icons/os_cachyos.png
    loader /EFI/systemd/systemd-bootx64.efi
}
C

if [[ $secure_boot == 1 ]]; then
  sbctl sign -s "$dir/refind_x64.efi" || fail "could not sign rEFInd; no boot entry was made"
fi

entry() { efibootmgr | sed -nE "s/^Boot([0-9A-Fa-f]{4})\*? $label(\t.*)?$/\1/p" | head -n1; }
num=$(entry)
if [[ -z $num ]]; then
  # --create-only leaves the boot order alone.
  efibootmgr --quiet --create-only --disk "/dev/$disk" --part "$partnum" \
    --loader '\EFI\refind\refind_x64.efi' --label "$label"
  num=$(entry)
fi
[[ -n $num ]] || fail "the firmware did not keep the boot entry"
efibootmgr --quiet --bootnext "$num"

echo; efibootmgr
if grep -qi bitlocker <<<"$(lsblk -no FSTYPE)"; then
  echo; echo "BitLocker found: have your recovery key to hand before starting Windows from rEFInd."
fi
echo; echo "Step 1 done. The NEXT boot only will show rEFInd; after that it's back to normal."
echo "Restart and try Windows first. Then, back in CachyOS, run this again, restart,"
echo "choose CachyOS in rEFInd, and run 2-switch.sh straight after."
