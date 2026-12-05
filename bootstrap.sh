#!/usr/bin/env bash
# Usage: curl -fsSL https://raw.githubusercontent.com/drae/dotfiles/main/bootstrap.sh | bash

set -euo pipefail

readonly DOTFILES_REPO_URL="https://github.com/drae/dotfiles"
readonly AGE_KEY="$HOME/.config/chezmoi/key.txt"

# WSL: fetch the age key from OneDrive (via the Windows profile dir, so the Windows username needn't match)
if [ ! -f "$AGE_KEY" ] && grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null; then
    win_home="$(wslpath "$(cmd.exe /C "echo %USERPROFILE%" 2>/dev/null | tr -d '\r')" 2>/dev/null || true)"
    onedrive_key="${win_home:-/mnt/c/Users/$USER}/OneDrive/Authentication/age/key.txt"
    if [ -f "$onedrive_key" ]; then
        mkdir -p "$(dirname "$AGE_KEY")"
        (
            umask 077 # set before the redirect below creates the file, so it's 0600 from the start
            if [ -r "$onedrive_key" ]; then
                cat "$onedrive_key"
            else
                # Unreadable from Linux: e.g. /mnt/c over virtiofs shows WSL metadata stored on the file
                # as root:root 0600. Read it as the Windows user instead (Windows ACLs allow it).
                cmd.exe /C type "$(wslpath -w "$onedrive_key")" 2>/dev/null | tr -d '\r'
            fi >"$AGE_KEY.tmp" 2>/dev/null
        ) || true
        if grep -q '^AGE-SECRET-KEY-' "$AGE_KEY.tmp" 2>/dev/null; then
            mv "$AGE_KEY.tmp" "$AGE_KEY"
            echo "Copied age key from OneDrive ($onedrive_key)"
        else
            rm -f "$AGE_KEY.tmp"
            echo "WARNING: couldn't read $onedrive_key - is OneDrive running/synced?" >&2
        fi
    fi
fi

if [ ! -f "$AGE_KEY" ]; then
    echo "WARNING: no age key at $AGE_KEY - encrypted files (SSH keys) will be skipped." >&2
    echo "         Copy the key there and re-run 'chezmoi apply' afterwards." >&2
fi

if command -v chezmoi >/dev/null; then
    chezmoi=chezmoi
else
    bin_dir="$HOME/.local/bin"
    chezmoi="$bin_dir/chezmoi"
    if command -v curl >/dev/null; then
        sh -c "$(curl -fsSL https://get.chezmoi.io)" -- -b "$bin_dir"
    elif command -v wget >/dev/null; then
        sh -c "$(wget -qO- https://get.chezmoi.io)" -- -b "$bin_dir"
    else
        echo "To install chezmoi, you must have curl or wget installed." >&2
        exit 1
    fi
fi

# exec: replace current process with chezmoi init
exec "$chezmoi" init --apply "${DOTFILES_REPO_URL}"
