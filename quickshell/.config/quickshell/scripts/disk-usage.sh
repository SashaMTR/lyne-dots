#!/usr/bin/env bash
# Largest first-level directories on the root filesystem.
set -u
for base in /home/sasha /var /usr /opt /srv; do
    [ -d "$base" ] || continue
    du -x -B1 --max-depth=1 "$base" 2>/dev/null
done | sort -n | tail -n 15 | tac
