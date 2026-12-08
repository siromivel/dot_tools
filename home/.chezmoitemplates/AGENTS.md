<!-- Managed by dot_tools (home/.chezmoitemplates/AGENTS.md); edits here are overwritten.
     Add your own instructions in ~/.local/share/dot_tools/private/agents/AGENTS.md (shared)
     or ~/.config/dot_tools/local/agents/AGENTS.md (this machine), then `chezmoi apply`. -->
# Global agent instructions

## Environment

- This machine is `{{ .chezmoi.hostname }}` ({{ .chezmoi.os }}, dot_tools role `{{ .role }}`). Sessions usually run inside tmux, sometimes on a remote host over ssh.
- Parallel agents each work in their own git worktree, created with `wt` as sibling directories named `<repo>.wt/<branch>`. Stay inside your own worktree and branch. Don't modify the main checkout or other worktrees unless asked.
{{- /* List only the tools this machine actually has (checked on `chezmoi apply`). */}}
{{- $has := dict }}
{{- range list "rg" "fd" "ast-grep" "jq" "yq" "gh" "tea" }}{{ if or (lookPath .) (stat (joinPath $.chezmoi.homeDir ".local/bin" .)) }}{{ $_ := set $has . true }}{{ end }}{{ end }}
{{- if $has }}

## Command-line tools

Installed here; prefer them to the classic tools where they fit:
{{- if or $has.rg $has.fd }}
- {{ if $has.rg }}`rg` (ripgrep) to search file contents{{ end }}{{ if and $has.rg $has.fd }}; {{ end }}{{ if $has.fd }}`fd` to find files by name{{ end }}.
{{- end }}
{{- if index $has "ast-grep" }}
- `ast-grep` for syntax-aware search and rewrites, e.g. `ast-grep run -p 'console.log($$$A)' -r 'logger.debug($$$A)' -l ts` (previews; add `-U` to apply).
{{- end }}
{{- if or $has.jq $has.yq }}
- {{ if $has.jq }}`jq` for JSON{{ end }}{{ if and $has.jq $has.yq }}, {{ end }}{{ if $has.yq }}`yq` (mikefarah, jq-style syntax) for YAML{{ end }}.
{{- end }}
{{- if or $has.gh $has.tea }}
- {{ if $has.gh }}`gh` for GitHub{{ end }}{{ if and $has.gh $has.tea }} and {{ end }}{{ if $has.tea }}`tea` for Gitea{{ end }} (issues, pull requests, releases, CI). Check `git remote -v` to see which host a repo uses.
{{- end }}
{{- end }}

## Secrets

- Never read, print, copy or summarize anything under `~/.config/dot_tools/local/` (including `secrets.env`), and don't run `secret get` or `secret list`.
- If a command needs a credential, ask the user to run it as `secret run NAME -- <command>`, or to provide a narrowly scoped token for the task.
- Never put secrets or machine-specific details (tokens, hostnames, IPs, usernames, internal URLs) into code, configs, commits, logs or messages.
- Commits may be checked by a gitleaks pre-commit hook. If it blocks a commit, remove the secret; never bypass it with `--no-verify`.

## Git

- Don't push, force-push, rewrite published history or open pull requests unless asked.
- Prefer small, focused commits on your worktree's branch.
{{- $private := joinPath .chezmoi.homeDir ".local/share/dot_tools/private/agents/AGENTS.md" }}
{{- $local := joinPath .chezmoi.homeDir ".config/dot_tools/local/agents/AGENTS.md" }}
{{- if stat $private }}

{{ include $private | trim }}
{{- end }}
{{- if stat $local }}

{{ include $local | trim }}
{{- end }}
