#!/usr/bin/env bash
# JSON summary for BootJournalService.qml
set -u
current=$(journalctl -b -p 3 --no-pager -o short-iso 2>/dev/null || true)
previous=$(journalctl -b -1 -p 3 --no-pager 2>/dev/null | sed '/^$/d' | wc -l)
count=$(printf '%s\n' "$current" | sed '/^$/d' | wc -l)
lines=$(printf '%s\n' "$current" | tail -n 8 | jq -R . | jq -s .)
jq -n --argjson count "$count" --argjson previous "$previous" --argjson lines "$lines" \
    '{count: $count, previous: $previous, lines: $lines}'
