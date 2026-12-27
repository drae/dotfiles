1. Copy the age identity (OneDrive: `Authentication/age/key.txt`) to `~/.config/chezmoi/key.txt` (`chmod 600`).
   On WSL the bootstrap does this automatically. Without it, encrypted files (SSH keys) are skipped.
2. Run:

   ```sh
   curl -fsSL https://raw.githubusercontent.com/drae/dotfiles/main/bootstrap.sh | bash
   ```

The GitHub token used by `mise install` (to avoid API rate limits) lives age-encrypted in
`home/.github-token.age`. To replace it: `printf '%s' "$TOKEN" | chezmoi encrypt > home/.github-token.age`

`chezmoi add`/`edit` commit but don't push (the repo is public): check what's going out with
`chezmoi git log -- -p @{u}..`, then `chezmoi git push`. `czmerge` merges only Renovate's PRs; review anything else by hand.

## Niri desktop

Niri + Noctalia v5, with a glass look (`niri/cfg/glass.kdl`) and Rainmeter-style tiles (the `squares` plugin).
`niri-stash` adds minimise (`Mod+M`), restore (`Mod+Shift+M`) and show desktop (`Mod+D`). `Mod+grave` drops down a Ghostty terminal, `Mod+Shift+/` shows every shortcut (the `keybinds` plugin), `Mod+Y` opens Yazi.

Not in the repo, so restore by hand on a new machine:

- **Fonts:** copy Poiret One, Roboto Light and Code Bold from the Rainmeter skins in OneDrive to `~/.local/share/fonts`.
- **Wallpaper:** comes from OneDrive (`Pictures/Backgrounds`).
- **Apps:** `pacman -S discord ghostty ghostty-nautilus xdg-terminal-exec papirus-icon-theme qt5ct qt6ct yazi resvg gst-plugins-good`.
- **Home Assistant window (`Mod+A`):** a small Rust app, `hass-dashboard`. Build it from its own repo, and put the
  dashboard address in `~/.config/hass-dashboard-url`.
- **Icons:** run `~/.local/share/icon-setup/papirus-gruvbox.sh`, then
  `gsettings set org.gnome.desktop.interface icon-theme Papirus-Gruvbox`.
- **Cursor:** put the Gruvbox variant from [sainnhe/capitaine-cursors](https://github.com/sainnhe/capitaine-cursors/releases)
  in `~/.local/share/icons/capitaine-cursors-gruvbox`, then
  `gsettings set org.gnome.desktop.interface cursor-theme capitaine-cursors-gruvbox`.
- **Login screen:** run `~/.local/share/greeter-setup/1-install.sh`, sync from Noctalia's Security settings, then `2-switch.sh`,
  `3-glass.sh` (blur) and `4-layout.sh` (clock and font). `rollback.sh` goes back to SDDM.
- **Boot menu:** run `~/.local/share/refind-setup/1-install.sh` (rEFInd in front of systemd-boot, for one trial boot) and
  try Windows; run it again and pick CachyOS, then `2-switch.sh` to keep it. `rollback.sh` goes back to systemd-boot alone.

## Handy commands

- `czup`: update everything - `chezmoi update`, then zinit, tmux and neovim plugins and the tldr pages.
- `czmerge`: merge the open Renovate PRs, then `chezmoi update`.
- `git dd` / `ds` / `dl`: `diff` / `show` / `log -p` through delta (plain git commands stay plain). In lazygit, `|` switches between delta and lazygit's own diff view.
- `/czcheck` in Claude Code: a read-only health check of the dotfiles on this machine.

Commits to this repo run gitleaks (and a few other checks) through pre-commit, installed by `chezmoi apply`.
