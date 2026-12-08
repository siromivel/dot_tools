#!/bin/sh
# Set up, re-configure or remove dot_tools on this machine.
#
#   ./install.sh                first time: asks for role + optional private-layer repo, applies
#   ./install.sh --reconfigure  asks both questions again (e.g. picked the wrong role), applies,
#                               and removes files the new answers no longer install
#   ./install.sh --uninstall    removes dot_tools' files from $HOME (restoring any
#                               *.pre-dot_tools backups) and chezmoi's config and state
#
# Fresh machine: git clone <repo> ~/Code/dot_tools && ~/Code/dot_tools/install.sh
# Installs chezmoi to ~/.local/bin if missing (no root needed, works on TrueNAS).
set -eu

repo="$(cd "$(dirname "$0")" && pwd)"

usage() { sed -n '2,11s/^# \{0,1\}//p' "$0"; }

ensure_chezmoi() {
  if ! command -v chezmoi >/dev/null 2>&1; then
    if [ ! -x "$HOME/.local/bin/chezmoi" ]; then
      sh -c "$(curl -fsLS get.chezmoi.io)" -- -b "$HOME/.local/bin"
    fi
    PATH="$HOME/.local/bin:$PATH"
  fi
}

# Absolute paths of the files dot_tools writes outright. Leaves out create_ files
# (written once and then yours, e.g. secrets.env) and modify_ files (dot_tools
# entries merged into a file you own, e.g. ~/.claude/settings.json).
owned_files() {
  chezmoi --source "$repo" managed --include=files,symlinks --exclude=externals \
    --path-style=source-absolute 2>/dev/null |
    while IFS= read -r src; do
      case "${src##*/}" in create_* | modify_*) continue ;; esac
      chezmoi --source "$repo" target-path "$src"
    done
}

# Remove each path read from stdin, or put back its *.pre-dot_tools backup.
remove_files() {
  while IFS= read -r t; do
    [ -e "$t" ] || [ -L "$t" ] || continue
    if [ -e "$t.pre-dot_tools" ]; then
      mv -f "$t.pre-dot_tools" "$t"
      echo "restored ~/${t#"$HOME"/} from its .pre-dot_tools backup"
    else
      rm -f "$t"
      echo "removed  ~/${t#"$HOME"/}"
    fi
    rmdir -p "$(dirname "$t")" 2>/dev/null || true # drop directories left empty
  done
}

install() {
  # Secret scanning on every commit to this repo.
  git -C "$repo" config core.hooksPath .githooks
  ensure_chezmoi
  # --source points chezmoi at this checkout; the generated config remembers it,
  # so later `chezmoi apply` / `chezmoi diff` work without flags.
  chezmoi init --source "$repo" --apply "$@"
  apply_again
}

# chezmoi applies targets in name order, so ~/.claude, ~/.codex and ~/.config/opencode
# are written before the private layer (~/.local/share/dot_tools/private) is cloned or
# pulled. A second pass gives them its agents/AGENTS.md.
apply_again() {
  if [ -d "$HOME/.local/share/dot_tools/private" ]; then chezmoi apply; fi
}

reconfigure() {
  ensure_chezmoi
  before="$(mktemp)"
  after="$(mktemp)"
  trap 'rm -f "$before" "$after"' EXIT
  owned_files | sort >"$before"
  chezmoi init --source "$repo" --prompt --apply "$@"
  apply_again
  owned_files | sort >"$after"
  comm -23 "$before" "$after" | remove_files
}

uninstall() {
  ensure_chezmoi
  files="$(owned_files)"
  echo "This removes dot_tools from this machine:"
  [ -z "$files" ] || printf '%s\n' "$files" | sed "s|^$HOME/|  ~/|"
  echo "  chezmoi's config and state in ~/.config/chezmoi"
  echo "Files with a .pre-dot_tools backup get the backup back instead."
  printf 'Continue? [y/N] '
  read -r answer
  case "$answer" in y | Y | yes) ;; *) echo "Nothing changed."; exit 1 ;; esac

  [ -z "$files" ] || printf '%s\n' "$files" | remove_files
  # chezmoi's own config and state, but not this checkout (which `chezmoi purge` would delete).
  cfg="${XDG_CONFIG_HOME:-$HOME/.config}/chezmoi"
  rm -f "$cfg/chezmoi.toml" "$cfg/chezmoistate.boltdb"
  rmdir "$cfg" 2>/dev/null || true

  cat <<EOF

Done. Left in place:
  - this checkout ($repo); reinstall with ./install.sh
  - the local layer ~/.config/dot_tools/local (incl. secrets.env) and the private
    layer clone ~/.local/share/dot_tools/private, if any
  - installed packages, and chezmoi itself
  - dot_tools' rules merged into ~/.claude/settings.json and
    ~/.config/opencode/opencode.json. Claude's Stop/Notification hooks there call
    ~/.local/bin/agent-bell, now removed: delete those hooks if you're not reinstalling.
EOF
}

case "${1:-}" in
  -h | --help) usage ;;
  --reconfigure) shift; reconfigure "$@" ;;
  --uninstall) shift; uninstall ;;
  *) install "$@" ;;
esac
