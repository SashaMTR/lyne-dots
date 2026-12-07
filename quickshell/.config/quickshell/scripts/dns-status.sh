#!/usr/bin/env bash
# Unbound stats and blocklist status as JSON.
set -u
stats=$(sudo -n unbound-control stats_noreset 2>/dev/null || true)
queries=$(printf '%s\n' "$stats" | awk -F= '/^total.num.queries=/ {print $2; exit}')
hits=$(printf '%s\n' "$stats" | awk -F= '/^total.num.cachehits=/ {print $2; exit}')
miss=$(printf '%s\n' "$stats" | awk -F= '/^total.num.cachemiss=/ {print $2; exit}')
[ -z "$queries" ] && queries=$(printf '%s\n' "$stats" | awk -F= '/num.queries=/ {s += $2} END {print s+0}')
[ -z "$hits" ] && hits=$(printf '%s\n' "$stats" | awk -F= '/num.cachehits=/ {s += $2} END {print s+0}')
[ -z "$miss" ] && miss=$(printf '%s\n' "$stats" | awk -F= '/num.cachemiss=/ {s += $2} END {print s+0}')
blockfile=/etc/unbound/blocklist.conf
block_count=0
block_age=0
if [ -r "$blockfile" ]; then
    block_count=$(wc -l < "$blockfile")
    block_age=$(( $(date +%s) - $(stat -c %Y "$blockfile") ))
fi
last=$(systemctl show -p InactiveEnterTimestamp --value dns-blocklist.service 2>/dev/null || true)
jq -n --argjson queries "${queries:-0}" --argjson hits "${hits:-0}" --argjson miss "${miss:-0}" \
    --argjson blockCount "$block_count" --argjson blockAge "$block_age" --arg last "$last" \
    '{queries: $queries, hits: $hits, miss: $miss, blockCount: $blockCount, blockAge: $blockAge, last: $last}'
