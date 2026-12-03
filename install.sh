#!/bin/sh
# Bootstrap a machine from this repo.
#   Local checkout:  ./install.sh
#   Fresh machine:   git clone <repo> ~/Code/dot_tools && ~/Code/dot_tools/install.sh
# Installs chezmoi to ~/.local/bin if missing (no root needed, works on TrueNAS),
# asks once for this machine's role and optional private-layer repo, then applies.
set -eu

repo="$(cd "$(dirname "$0")" && pwd)"

# Secret scanning on every commit to this repo.
git -C "$repo" config core.hooksPath .githooks

if ! command -v chezmoi >/dev/null 2>&1; then
  if [ ! -x "$HOME/.local/bin/chezmoi" ]; then
    sh -c "$(curl -fsLS get.chezmoi.io)" -- -b "$HOME/.local/bin"
  fi
  PATH="$HOME/.local/bin:$PATH"
fi

# --source points chezmoi at this checkout; the generated config remembers it,
# so later `chezmoi apply` / `chezmoi diff` work without flags.
exec chezmoi init --source "$repo" --apply "$@"
