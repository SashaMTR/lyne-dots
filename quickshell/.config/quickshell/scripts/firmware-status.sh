#!/usr/bin/env bash
# fwupd devices and updates as JSON.
set -u
devices=$(fwupdmgr get-devices --json 2>/dev/null || echo '{"Devices":[]}')
updates=$(fwupdmgr get-updates --json 2>/dev/null || echo '{"Devices":[]}')
jq -n --argjson devices "$devices" --argjson updates "$updates" '{devices: $devices, updates: $updates}'
