#!/usr/bin/env bash
# Usage: curl -fsSL https://raw.githubusercontent.com/drae/dotfiles/main/bootstrap.sh | bash

set -euo pipefail

readonly DOTFILES_REPO_URL="https://github.com/drae/dotfiles"
readonly AGE_KEY="$HOME/.config/chezmoi/key.txt"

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
