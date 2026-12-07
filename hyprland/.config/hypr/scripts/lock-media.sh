#!/bin/sh
# Now playing line for hyprlock; prints nothing when no player is running.
playerctl metadata --format '{{artist}} — {{title}}' 2>/dev/null || true
