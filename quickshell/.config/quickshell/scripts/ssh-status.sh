#!/usr/bin/env bash
# SSH server exposure and recent authentication failures.
set -u
port=$(ss -tlnp 2>/dev/null | awk '/sshd/ {split($4, a, ":"); print a[length(a)]; exit}')
[ -z "${port:-}" ] && port=22
failed=$(sudo -n journalctl -u sshd -b --no-pager 2>/dev/null | grep -ci 'Failed password' || true)
recent=$(sudo -n journalctl -u sshd -b --no-pager 2>/dev/null | grep -i 'Failed password' | tail -5 | jq -R . | jq -s .)
keys=0
if [ -r "$HOME/.ssh/authorized_keys" ]; then
    keys=$(grep -vcE '^\s*(#|$)' "$HOME/.ssh/authorized_keys" || true)
fi
conf=$(sudo -n sshd -T 2>/dev/null || true)
password_auth=$(printf '%s\n' "$conf" | awk 'tolower($1)=="passwordauthentication" {print $2; exit}')
root_login=$(printf '%s\n' "$conf" | awk 'tolower($1)=="permitrootlogin" {print $2; exit}')
jq -n --arg port "$port" --argjson failed "${failed:-0}" --argjson keys "${keys:-0}" \
    --arg passwordAuth "${password_auth:-}" --arg rootLogin "${root_login:-}" --argjson recent "$recent" \
    '{port: $port, failed: $failed, keys: $keys, passwordAuth: $passwordAuth, rootLogin: $rootLogin, recent: $recent}'
