#!/bin/sh
# Store one clipboard selection, unless the history is paused, the focused
# application is ignored, or the selection is marked sensitive.
set -u

state="$HOME/.config/quickshell/state.json"
get() {
    jq -r "$1 // empty" "$state" 2>/dev/null || true
}

[ "$(get '.clipboard.pause')" = "true" ] && exit 0

ignore=$(get '.clipboard.ignoreApps')
if [ -n "$ignore" ] && command -v hyprctl >/dev/null 2>&1; then
    class=$(hyprctl activewindow -j 2>/dev/null | jq -r '.class // empty' 2>/dev/null || true)
    if [ -n "$class" ] && printf '%s\n' "$ignore" | tr ',' '\n' | sed 's/^ *//; s/ *$//' | grep -Fxiq "$class"; then
        exit 0
    fi
fi

if [ "$(get '.clipboard.skipSensitive')" != "false" ]; then
    types=$(wl-paste --list-types 2>/dev/null || true)
    if printf '%s\n' "$types" | grep -qi 'passwordManagerHint'; then
        exit 0
    fi
fi

max=$(get '.clipboard.maxItems')
[ -n "$max" ] || max=750
exec cliphist -max-items "$max" store
