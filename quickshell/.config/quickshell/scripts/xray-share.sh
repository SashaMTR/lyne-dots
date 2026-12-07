#!/usr/bin/env bash
# Build a VLESS share link from the first Xray inbound and make a QR code.
set -u
config=/usr/local/etc/xray/config.json
id=$(sudo -n jq -r '.inbounds[0].settings.clients[0].id // empty' "$config" 2>/dev/null)
port=$(sudo -n jq -r '.inbounds[0].port // empty' "$config" 2>/dev/null)
flow=$(sudo -n jq -r '.inbounds[0].settings.clients[0].flow // empty' "$config" 2>/dev/null)
network=$(sudo -n jq -r '.inbounds[0].streamSettings.network // "tcp"' "$config" 2>/dev/null)
security=$(sudo -n jq -r '.inbounds[0].streamSettings.security // empty' "$config" 2>/dev/null)
sni=$(sudo -n jq -r '.inbounds[0].streamSettings.realitySettings.serverNames[0] // empty' "$config" 2>/dev/null)
private=$(sudo -n jq -r '.inbounds[0].streamSettings.realitySettings.privateKey // empty' "$config" 2>/dev/null)
sid=$(sudo -n jq -r '.inbounds[0].streamSettings.realitySettings.shortIds[0] // empty' "$config" 2>/dev/null)
[ -n "$id" ] && [ -n "$port" ] && [ -n "$private" ] || { echo "missing config" >&2; exit 1; }
public_key=$(xray x25519 -i "$private" 2>/dev/null | awk -F': ' '/Password \(PublicKey\)/ {print $2; exit}')
[ -n "$public_key" ] || exit 1
ip=$(curl -4 -fsS --max-time 5 https://api.ipify.org 2>/dev/null || true)
[ -n "$ip" ] || exit 1
link="vless://$id@$ip:$port?encryption=none&security=$security&sni=$sni&fp=chrome&pbk=$public_key&sid=$sid&type=$network&flow=$flow#CachyOS-Xray"
dir="$HOME/Images"
mkdir -p "$dir" || exit 1
out="$dir/Xray-$(date +%Y-%m-%d_%H-%M-%S).png"
qrencode -o "$out" -t PNG32 -s 8 -m 2 -- "$link" || exit 1
printf '%s' "$link" | wl-copy
echo "$out"
