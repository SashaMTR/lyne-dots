#!/usr/bin/env bash
# Print up to three dominant hex colors of an image (poster/thumbnail allowed).
set -uo pipefail
path="${1:-}"
[ -f "$path" ] || exit 0
command -v magick >/dev/null 2>&1 || exit 0
magick "$path" -resize 160x160^ -gravity center -extent 160x160 \
    -background "#000000" -alpha remove -alpha off \
    -colors 3 -unique-colors -depth 8 txt:- 2>/dev/null \
    | grep -oE '#[0-9A-Fa-f]{6}' | head -3 | tr '\n' ' '
