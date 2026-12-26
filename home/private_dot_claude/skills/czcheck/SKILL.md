---
name: czcheck
description: Health check of the chezmoi dotfiles on this machine - drift, pending scripts, the source repo's git state, open PRs. Read-only.
disable-model-invocation: true
allowed-tools: Bash(chezmoi status:*), Bash(chezmoi diff:*), Bash(chezmoi doctor:*), Bash(chezmoi managed:*), Bash(chezmoi unmanaged:*), Bash(chezmoi source-path:*), Bash(chezmoi git -- status:*), Bash(chezmoi git -- log:*), Bash(chezmoi git -- fetch:*), Bash(chezmoi git -- branch:*), Bash(gh pr list:*), Bash(mise outdated:*), Bash(mise doctor:*)
---

Check the state of the chezmoi-managed dotfiles on this machine and report. **Change nothing.**

Ground rules (the source repo, github.com/drae/dotfiles, is **public**):
- Never run `chezmoi add`, `re-add`, `edit`, `forget`, `apply` or `update`: `add`/`edit` commit
  straight away (`git.autoCommit`), and applying is the user's call.
- Never print secrets. Don't render or `chezmoi cat` encrypted files (`encrypted_*`, `*.age`).

Gather, in parallel where you can:
1. `chezmoi status` - files that differ from the source, and scripts that would run.
   For each changed file, `chezmoi diff <target>` and say which side moved: the live file (edited
   in place, e.g. by an app) or the source (not applied yet). `~/.claude/settings.json` is a modify
   template that merges keys, so only report it if a managed key differs.
2. The source repo: `chezmoi git -- fetch --quiet`, then `chezmoi git -- status -sb` and
   `chezmoi git -- log --oneline @{u}..` (commits not pushed - autoPush is off) and
   `chezmoi git -- log --oneline ..@{u}` (commits not pulled). Flag being on a branch other than main.
3. `chezmoi doctor` - report only `warning`/`error` rows. Ignore the `hardlink` error when it's
   just `/tmp` being on another filesystem.
4. Open PRs: `gh pr list -R drae/dotfiles`. Renovate's (`app/renovate`) are what `czmerge`
   merges; call out any PR not from Renovate, since `czmerge` won't touch it.
5. `mise outdated` - only as context: versions are pinned in mise/config.toml and bumped by
   Renovate, so an outdated tool usually means a Renovate PR is waiting.
6. `chezmoi unmanaged ~/.config` - mention new config dirs that look worth managing, but never
   suggest adding anything that holds credentials (gh hosts.yml, sops, docker, cloud CLIs).

Report as a short list grouped by: needs action / worth knowing / all clear. For each action,
give the exact command for the user to run (e.g. `chezmoi apply ~/.zshrc`, `chezmoi git push`,
`czmerge`), and don't run it.
