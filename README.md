1. Copy the age identity (OneDrive: `Authentication/age/key.txt`) to `~/.config/chezmoi/key.txt` (`chmod 600`).
   On WSL the bootstrap does this automatically. Without it, encrypted files (SSH keys) are skipped.
2. Run:

   ```sh
   curl -fsSL https://raw.githubusercontent.com/drae/dotfiles/main/bootstrap.sh | bash
   ```

The GitHub token used by `mise install` (to avoid API rate limits) lives age-encrypted in
`home/.github-token.age`. To replace it: `printf '%s' "$TOKEN" | chezmoi encrypt > home/.github-token.age`

## Niri desktop

Niri + Noctalia v5, with a glass look (`niri/cfg/glass.kdl`) and Rainmeter-style tiles (the `squares` plugin).
`niri-stash` adds minimise (`Mod+M`), restore (`Mod+Shift+M`) and show desktop (`Mod+D`).

Not in the repo, so restore by hand on a new machine:

- **Fonts:** copy Poiret One, Roboto Light and Code Bold from the Rainmeter skins in OneDrive to `~/.local/share/fonts`.
- **Wallpaper:** comes from OneDrive (`Pictures/Backgrounds`).
- **Apps:** `pacman -S discord` (its tray icon and notifications go through Noctalia).
- **Login screen:** run `~/.local/share/greeter-setup/1-install.sh`, sync from Noctalia's Security settings, then `2-switch.sh`
  and `3-glass.sh`. `rollback.sh` goes back to SDDM.
