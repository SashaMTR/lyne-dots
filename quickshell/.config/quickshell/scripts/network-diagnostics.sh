#!/usr/bin/env bash
# Basic network diagnostics as JSON.
set -u
public=$(curl -4 -fsS --max-time 5 https://api.ipify.org 2>/dev/null || true)
gateway=$(ip route 2>/dev/null | awk '/^default/ {print $3; exit}')
dns=$(resolvectl status 2>/dev/null | awk '/DNS Servers:|DNS Server:/ {print $3}' | paste -sd ', ' -)
ping_out=$(ping -c 4 -W 1 1.1.1.1 2>/dev/null || true)
ping_text=$(printf '%s\n' "$ping_out" | awk '/packet loss|rtt|min\/avg/ {print}' | paste -sd ' ' -)
jq -n --arg public "$public" --arg gateway "$gateway" --arg dns "$dns" --arg ping "$ping_text" \
    '{public: $public, gateway: $gateway, dns: $dns, ping: $ping}'
