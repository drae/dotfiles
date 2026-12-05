1. Copy the age identity (OneDrive: `Authentication/age/key.txt`) to `~/.config/chezmoi/key.txt` (`chmod 600`).
   On WSL the bootstrap does this automatically. Without it, encrypted files (SSH keys) are skipped.
2. Run:

   ```sh
   curl -fsSL https://raw.githubusercontent.com/drae/dotfiles/main/bootstrap.sh | bash
   ```

The GitHub token used by `mise install` (to avoid API rate limits) lives age-encrypted in
`home/.github-token.age`. To replace it: `printf '%s' "$TOKEN" | chezmoi encrypt > home/.github-token.age`
