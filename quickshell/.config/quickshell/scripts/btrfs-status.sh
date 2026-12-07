#!/usr/bin/env bash
# btrfs scrub status for the root filesystem.
set -u
scrub=$(sudo -n btrfs scrub status / 2>/dev/null || true)
last=$(systemctl show -p InactiveEnterTimestamp --value btrfs-scrub@-.service 2>/dev/null || true)
jq -n --arg scrub "$scrub" --arg last "$last" '{scrub: $scrub, last: $last}'
