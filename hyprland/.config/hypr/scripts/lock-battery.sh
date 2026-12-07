#!/bin/sh
# Battery line for hyprlock.
cap=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null)
st=$(cat /sys/class/power_supply/BAT0/status 2>/dev/null)
[ -n "$cap" ] && printf '%s%% · %s' "$cap" "$st"
