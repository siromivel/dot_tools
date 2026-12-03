<!-- Managed by dot-tools (home/.chezmoitemplates/AGENTS.md); edits here are overwritten.
     Add your own instructions in ~/.local/share/dot-tools/private/agents/AGENTS.md (shared)
     or ~/.config/dot-tools/local/agents/AGENTS.md (this machine), then `chezmoi apply`. -->
# Global agent instructions

## Environment

- This machine is `{{ .chezmoi.hostname }}` ({{ .chezmoi.os }}, dot-tools role `{{ .role }}`). Sessions usually run inside tmux, sometimes on a remote host over ssh.
- Parallel agents each work in their own git worktree, created with `wt` as sibling directories named `<repo>.wt/<branch>`. Stay inside your own worktree and branch. Don't modify the main checkout or other worktrees unless asked.

## Secrets

- Never read, print, copy or summarize anything under `~/.config/dot-tools/local/` (including `secrets.env`), and don't run `secret get` or `secret list`.
- If a command needs a credential, ask the user to run it as `secret run NAME -- <command>`, or to provide a narrowly scoped token for the task.
- Never put secrets or machine-specific details (tokens, hostnames, IPs, usernames, internal URLs) into code, configs, commits, logs or messages.
- Commits may be checked by a gitleaks pre-commit hook. If it blocks a commit, remove the secret; never bypass it with `--no-verify`.

## Git

- Don't push, force-push, rewrite published history or open pull requests unless asked.
- Prefer small, focused commits on your worktree's branch.
{{- $private := joinPath .chezmoi.homeDir ".local/share/dot-tools/private/agents/AGENTS.md" }}
{{- $local := joinPath .chezmoi.homeDir ".config/dot-tools/local/agents/AGENTS.md" }}
{{- if stat $private }}

{{ include $private | trim }}
{{- end }}
{{- if stat $local }}

{{ include $local | trim }}
{{- end }}
