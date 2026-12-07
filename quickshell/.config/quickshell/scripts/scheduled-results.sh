#!/usr/bin/env bash
# Result of the important oneshot/timer services, one per line:
# unit|result|last-inactive
set -u
for unit in fwupd-refresh.service dns-blocklist.service security-audit.service smart-short-test.service btrfs-scrub@-.service backup-critical-configs.service; do
    result=$(systemctl show -p Result --value "$unit" 2>/dev/null || true)
    last=$(systemctl show -p InactiveEnterTimestamp --value "$unit" 2>/dev/null || true)
    echo "$unit|$result|$last"
done
