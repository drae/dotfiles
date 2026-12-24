#!/usr/bin/env bash
# Builds "Papirus-Gruvbox" in ~/.local/share/icons: Papirus-Dark with Gruvbox Material folders.
# Re-run after a papirus-icon-theme update to pick up new folder icons.
set -euo pipefail

src=/usr/share/icons/Papirus
out="${XDG_DATA_HOME:-$HOME/.local/share}/icons/Papirus-Gruvbox"
front=d8a657 # folder body
back=b47109  # folder tab
glyph=504945 # symbol on the folder

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for size in 22 24 32 42 48 64 84 96 128; do
    places="$src/${size}x${size}/places"
    [[ -d $places ]] || continue
    mkdir -p "$tmp/${size}x${size}/places"
    # Every icon that ends up at a blue (default) folder, under each of its names.
    for icon in "$places"/*.svg; do
        real=$(readlink -f "$icon")
        [[ ${real##*/} == *-blue* ]] || continue
        printf '%s\t%s\n' "$real" "$tmp/${size}x${size}/places/${icon##*/}"
    done
done | while IFS=$'\t' read -r real dest; do
    sed "s/#5294e2/#$front/Ig; s/#4877b1/#$back/Ig; s/#1d344f/#$glyph/Ig" "$real" >"$dest"
done
dirs=()
for d in "$tmp"/*/places; do
    d=${d#"$tmp/"}
    dirs+=("$d")
done

{
    printf '[Icon Theme]\nName=Papirus-Gruvbox\nComment=Papirus-Dark with Gruvbox Material folders\n'
    printf 'Inherits=Papirus-Dark,Adwaita,hicolor\nDirectories=%s\n' "$(IFS=,; echo "${dirs[*]}")"
    for d in "${dirs[@]}"; do
        printf '\n[%s]\nContext=Places\nSize=%s\nType=Fixed\n' "$d" "${d%%x*}"
    done
} >"$tmp/index.theme"

chmod 755 "$tmp"
rm -rf "$out"
mkdir -p "${out%/*}"
cp -r "$tmp" "$out"
gtk-update-icon-cache -qf "$out" 2>/dev/null || true
echo "Built $out"
