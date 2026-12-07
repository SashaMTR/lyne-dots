#!/usr/bin/env bash
# Make a QR code from the clipboard and print its path.
set -u
text=$(timeout 3 wl-paste --no-newline 2>/dev/null) || exit 2
[ -n "$text" ] || exit 2
dir=$(xdg-user-dir PICTURES 2>/dev/null || true)
[ -n "$dir" ] && [ -d "$dir" ] || dir="$HOME/Images"
mkdir -p "$dir" || exit 1
out="$dir/QR-$(date +%Y-%m-%d_%H-%M-%S).png"
qrencode -o "$out" -t PNG32 -s 8 -m 2 -- "$text" || exit 1
echo "$out"
