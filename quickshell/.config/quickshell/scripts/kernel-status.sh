#!/usr/bin/env bash
# Kernel and boot entry status as JSON.
set -u
running=$(uname -r)
secure=$(sudo -n bootctl status 2>/dev/null | awk -F': ' '/Secure Boot:/ {print $2; exit}')
packages=$(pacman -Q 2>/dev/null | awk '$1 ~ /^(linux|linux-cachyos|linux-cachyos-lts|linux-cachyos-eac)$/ {print $1 "=" $2}')
boot=$(sudo -n bootctl list --no-pager 2>/dev/null || true)
jq -n --arg running "$running" --arg secure "$secure" --arg packages "$packages" --arg boot "$boot" \
    '{running: $running, secure: $secure, packages: $packages, boot: $boot}'
