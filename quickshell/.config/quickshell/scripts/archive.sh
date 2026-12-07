#!/usr/bin/env bash
# Compress a folder or extract an archive. With no path, ask with zenity.
set -u
dir="$HOME/Archives"
mkdir -p "$dir" || exit 1

compress() {
    local folder="$1"
    [ -n "$folder" ] || folder=$(zenity --file-selection --directory --title="Folder to compress" 2>/dev/null) || exit 0
    [ -d "$folder" ] || exit 2
    local base out
    base=$(basename "$folder")
    out="$dir/$base-$(date +%Y-%m-%d_%H-%M-%S).tar.gz"
    tar -czf "$out" -C "$(dirname "$folder")" "$base" || exit 1
    echo "$out"
}

extract() {
    local file="$1"
    [ -n "$file" ] || file=$(zenity --file-selection --title="Archive to extract" 2>/dev/null) || exit 0
    [ -f "$file" ] || exit 2
    local base out
    base=$(basename "$file")
    base="${base%.tar.gz}"
    base="${base%.tgz}"
    base="${base%.zip}"
    out="$dir/$base-$(date +%Y-%m-%d_%H-%M-%S)"
    mkdir -p "$out" || exit 1
    case "$file" in
        *.zip) unzip -q "$file" -d "$out" || exit 1 ;;
        *) tar -xf "$file" -C "$out" || exit 1 ;;
    esac
    echo "$out"
}

case "${1:-}" in
    compress) compress "${2:-}" ;;
    extract) extract "${2:-}" ;;
    *) echo "usage: archive.sh compress [folder] | extract [file]" >&2; exit 2 ;;
esac
