#!/bin/sh
# One-time, before dot_tools takes over ~/.zshrc and ~/.zshenv: keep a copy of any
# existing unmanaged versions so machine-specific lines (conda, nvm, ...) aren't lost.
# Move what you still need into ~/.config/dot_tools/local/zsh/*.zsh.
set -eu
for f in .zshrc .zshenv; do
  src="$HOME/$f"
  dest="$HOME/$f.pre-dot_tools"
  [ -f "$src" ] && [ ! -e "$dest" ] || continue
  grep -q 'managed by chezmoi' "$src" && continue
  cp -p "$src" "$dest"
  echo "[zsh] saved your previous ~/$f as ~/$f.pre-dot_tools;" \
    "move what you still need into ~/.config/dot_tools/local/zsh/*.zsh"
done
