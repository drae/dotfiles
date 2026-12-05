1. Copy the age identity (from the password manager) to `~/.config/chezmoi/key.txt` (`chmod 600`).
   Without it, encrypted files (SSH keys) are skipped.
2. Run:

   ```sh
   curl -fsSL https://raw.githubusercontent.com/drae/dotfiles/main/bootstrap.sh | bash
   ```

The GitHub token used by `mise install` (to avoid API rate limits) lives age-encrypted in
`home/.github-token.age`. To replace it: `printf '%s' "$TOKEN" | chezmoi encrypt > home/.github-token.age`
