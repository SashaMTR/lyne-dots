#!/usr/bin/env bash
# Status for the Xray VLESS server, key=value for XrayService.qml.
set -u
state=$(systemctl is-active xray 2>/dev/null || true)
pid=$(pgrep -f 'xray run -config' 2>/dev/null | head -1 || true)
etimes=0
rss=0
version=""
if [ -n "${pid:-}" ]; then
    read -r etimes rss <<< "$(ps -o etimes=,rss= -p "$pid" 2>/dev/null | awk '{print $1, $2}')"
    version=$(xray version 2>/dev/null | head -n 1)
fi

ports=$(sudo -n jq -r '[.inbounds[]?.port | select(. != null)] | join(" ")' /usr/local/etc/xray/config.json 2>/dev/null || true)
[ -z "$ports" ] && ports="443"
conns=0
for p in $ports; do
    n=$(ss -tn state established "( sport = :$p )" 2>/dev/null | tail -n +2 | wc -l)
    conns=$((conns + n))
done

printf 'state=%s\npid=%s\netimes=%s\nrss=%s\nconnections=%s\nversion=%s\n' \
    "$state" "${pid:-}" "${etimes:-0}" "${rss:-0}" "$conns" "$version"
