#!/bin/sh
# One-time: Manjaro's (and grml's/Prezto's) zsh config keeps history in ~/.zhistory;
# dot_tools uses ~/.zsh_history. Carry the old history over, oldest first.
# ~/.zhistory itself is left in place.
set -eu
old="$HOME/.zhistory"
new="$HOME/.zsh_history"
[ -s "$old" ] || exit 0
# Already merged (e.g. on a reinstall): the old file's last entry is in the new one.
[ -s "$new" ] && tail -n 1 "$old" | grep -qxF -f - "$new" && exit 0
if [ -s "$new" ]; then cat "$old" "$new" >"$new.tmp"; else cp "$old" "$new.tmp"; fi
chmod 600 "$new.tmp"
mv "$new.tmp" "$new"
echo "[zsh] merged ~/.zhistory into ~/.zsh_history"
