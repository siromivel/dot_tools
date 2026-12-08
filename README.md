# dot_tools

Easily manage local env(s) across various compute resources with a focus on parallelized agentic workflows.

Dotfiles, configs and scripts for my machines, managed with [chezmoi](https://chezmoi.io).
Background: [`dot_tools-spec-v0.md`](dot_tools-spec-v0.md).

This repo is designed to be **public**. Anything proprietary or secret lives in the
private or local layer (below), which this repo knows how to load but never contains.

## Machines and roles

Each machine picks a role once on `install.sh`; templates and package installs key off it.

| Role          | For                               | Gets                                              |
|---------------|-----------------------------------|---------------------------------------------------|
| `workstation` | the machine you sit at            | everything                                        |
| `runner`      | headless boxes that run agents    | tmux, harnesses, worktrees, agent containers      |
| `gpu`         | local model serving               | shell, tmux, harnesses optional                   |
| `nas`         | storage appliances                | `$HOME` dotfiles only, never installs packages    |

## Usage

```sh
./install.sh               # first time on a machine (asks for role + optional private repo)
./install.sh --reconfigure # answer both again (wrong role?), apply, drop files the new role doesn't get
./install.sh --uninstall   # remove dot_tools' files from $HOME, restoring *.pre-dot_tools backups
chezmoi diff               # preview what would change in $HOME
chezmoi apply              # apply after editing files under home/
```

`--uninstall` lists what it will remove and asks first. It keeps this checkout, the
local and private layers (incl. `secrets.env`), installed packages, and the entries
dot_tools merged into Claude's and opencode's settings files.

## Layers

| Layer       | Location                            | In git?                              | For                                         |
|-------------|-------------------------------------|--------------------------------------|---------------------------------------------|
| **public**  | this repo                           | yes, public                          | generic configs, scripts, extension hooks   |
| **private** | `~/.local/share/dot_tools/private`  | optional *private* repo of your own  | proprietary/personal config shared across your machines |
| **local**   | `~/.config/dot_tools/local`         | never                                | this machine only, incl. `secrets.env`      |

Configs managed here load the private then local layer if present (local wins):

```
<layer>/
  tmux/*.conf       sourced at the end of ~/.tmux.conf
  zsh/*.zsh         sourced near the end of ~/.zshrc (toolchains like conda/nvm, aliases)
  agents/AGENTS.md  appended to every agent harness's global instructions
  ssh/*.conf        extra hosts offered by `dev`
```

More hooks (git, ssh config, bin) are added as those configs land.
The private repo is cloned by chezmoi when `private_repo` is set and gets the same
secret-scan hook as this repo. Add, change or drop it any time with
`./install.sh --reconfigure` (dropping it stops updates but leaves the clone in place).
chezmoi pulls it about weekly; to pick up a push now, run
`chezmoi apply --refresh-externals && chezmoi apply` (the second apply is needed because
agent configs like `~/.claude` are written before the private layer is pulled).

## Secrets

Secrets are fetched **on demand** rather than exported into every shell, so agents
started from a shell don't inherit them by default.

```sh
secret get OPENAI_API_KEY                   # print one value
secret run HF_TOKEN -- huggingface-cli ...   # run one command with only that secret
secret list                                 # names only
secret where HF_TOKEN                       # which backend answered
```

Lookup order, first match wins:

1. **Vaultwarden / Bitwarden via [`rbw`](https://github.com/doy/rbw)**, if installed and
   configured (`rbw config set base_url https://<vaultwarden>`, `rbw config set email ...`,
   `rbw login`). On macOS `brew install rbw`; Debian doesn't package it, so use
   `cargo install --locked rbw` or a release binary. Store each secret as a login item named `NAME` (password field) in a
   folder called `dot_tools`.
2. **`~/.config/dot_tools/local/secrets.env`**: `NAME=value` lines, mode 0600, never
   committed, excluded from Time Machine on macOS. Exclude this path from any other
   backup/sync of home directories (e.g. rsync to a NAS).

Neither is required; machines can move to the vault one at a time.

**Guards against committing secrets** (this repo and the private layer):
- `.githooks/pre-commit` runs `gitleaks` on staged changes and refuses to commit if
  gitleaks is missing. `install.sh` enables it (`core.hooksPath`).
- `.github/workflows/secret-scan.yml` rescans full history on every push/PR, as a
  backstop for `--no-verify` or machines without the hook.
- `.gitignore` excludes `*.local`, `.env*`, `secrets.env`, keys and certs.
- On GitHub, also enable *Secret scanning → Push protection* in the repo settings.

## Layout

```
.chezmoiroot                 # tells chezmoi the managed tree lives in home/
.githooks/pre-commit         # gitleaks secret scan
.github/workflows/           # CI secret scan
install.sh                   # bootstrap (installs chezmoi without root if needed)
home/
  .chezmoi.toml.tmpl         # per-machine prompts: role, private_repo
  .chezmoiexternal.toml.tmpl # clones the private layer when configured
  .chezmoidata/packages.yaml # CLI packages per OS (+ workstation-only extras)
  run_*                      # package install, zsh dotfile backup, private-layer hook, backup exclusion
  .chezmoiignore             # skips harness configs on nas or where the harness isn't installed
  .chezmoitemplates/AGENTS.md # shared global agent instructions (+ private/local layers)
  dot_tmux.conf.tmpl         # -> ~/.tmux.conf
  dot_zshrc.tmpl, dot_zshenv.tmpl # -> ~/.zshrc, ~/.zshenv
  dot_config/ghostty/        # -> ~/.config/ghostty (workstation only)
  dot_local/bin/             # -> ~/.local/bin: secret, dev, wt, agent-bell
  dot_config/literal_dot_tools/ # -> ~/.config/dot_tools (local layer skeleton)
  dot_config/opencode/       # -> ~/.config/opencode: AGENTS.md, permissions, bell plugin
  dot_pi/agent/              # -> ~/.pi/agent: AGENTS.md, bell extension
  private_dot_claude/        # -> ~/.claude: CLAUDE.md, settings.json merge (permissions, sandbox, bell hooks)
  private_dot_codex/         # -> ~/.codex: AGENTS.md
```

## Scripts

- `dev`: pick a project, tmux session or ssh host (fzf) and attach. New project
  sessions get an `agent` window running your harness and a `shell` window.
- `wt <branch>`: one git worktree + tmux window + agent per parallel task, under
  `<repo>.wt/<branch>`. Also `wt go`, `wt ls`, `wt rm`.
- `agent-bell`: called by harness hooks; rings the bell in the agent's tmux pane
  when it finishes or needs input.
- `secret`: on-demand secrets (see above).

`dev` and `wt` start `$DOT_TOOLS_AGENT` (default `claude`); override with `-a`.

## Shell

Plain zsh, no framework. Every role gets a large shared history, full tab completion
(menu, case-insensitive), colours and the prompt; `workstation` also gets the fzf,
zoxide, autosuggestion and syntax-highlighting add-ons. The first `chezmoi apply`
saves any previous `~/.zshrc` / `~/.zshenv` as `*.pre-dot_tools`; move what you still
need into `<layer>/zsh/*.zsh`.

- Prompt: `[user@host ]~/path branch+* (venv) $`. Host only over ssh, in the role
  colour; `+` staged, `*` unstaged changes; red `$` and `✘N` on the right after a
  failure; `took 12s` for commands over 3s.
- `↑`/`↓` search history for what's already typed; `Ctrl-R` fuzzy history (fzf).
- `Ctrl-T` insert a file path, `Alt-C` cd into a subdirectory, `z foo` / `zi` jump to
  frequent directories.
- Type a directory to cd into it; `d` lists recent ones, `1`..`9` go back to one.
- `ll`, `la`, `lt` (tree) use eza when present. `ls`/`cat` stay untouched because agents
  inherit shell aliases. `Ctrl-X Ctrl-E` edits the command line in `$EDITOR`.

Agents get `rg`, `fd`, `ast-grep`, `jq`, `yq`, `gh` and `tea` (listed in their
AGENTS.md on machines that have them). On Linux, `tea` is a pinned, checksum-verified
release binary in `~/.local/bin`; yq and ast-grep come from pacman but aren't installed
on apt/dnf machines yet. History from Manjaro's `~/.zhistory` is merged into
`~/.zsh_history` on the first apply.

**Terminal:** Ghostty on the workstation (`dot_config/ghostty/config.ghostty`). Its
ssh integration installs Ghostty's terminfo on remote hosts on first connect, so
colours and keys work there too.

## tmux cheatsheet

- Prefix `C-a`. Splits: `|` `-`. Panes: `h j k l` (resize with capitals). Reload: `r`.
- **F12** turns the outer tmux off so keys reach a nested (ssh) tmux; status shows `OFF`.
- Status accent colour = machine role (blue workstation, green runner, yellow gpu, pink nas).
- A bell in a pane (agent waiting) highlights its window red.
- Copy (`v`, `y`) uses OSC 52, so copies from remote sessions reach the Mac clipboard.

## License

[Apache-2.0](LICENSE)
