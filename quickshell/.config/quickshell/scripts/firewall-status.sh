#!/usr/bin/env bash
# ufw rules and listening ports as JSON.
set -u
ufw=$(sudo -n ufw status numbered 2>/dev/null || true)
ports=$(sudo -n ss -tulpn 2>/dev/null || true)
jq -n --arg ufw "$ufw" --arg ports "$ports" '{ufw: $ufw, ports: $ports}'
