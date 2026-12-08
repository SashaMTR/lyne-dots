#!/bin/bash
# wallpaper-fx.sh PATH [TYPE] [SPEED]
# Shader transitions adapted from diegoMalagrida/pocket-dots (GPL-3.0).
# Starts the shell's shader wallpaper transition (WallpaperFx.qml). It falls
# back to wallpaper-set.sh when the shell, the map generator or the old image
# is missing, so a wallpaper change always happens.
set -uo pipefail

path="$1"
type="${2:-fade}"
speed="${3:-normal}"

[[ -f "$path" ]] || {
    echo "not found: $path" >&2
    exit 3
}

here="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
wallfx="$here/wallfx"
qs_bin="${QS_BIN:-/usr/bin/qs}"

old="$(awww query 2>/dev/null | sed -n 's/.*currently displaying: image: //p' | head -n 1)"
if [[ -x "$wallfx" && -n "$old" && -f "$old" ]]; then
    eleccion="$("$wallfx" elige "$path" 2>/dev/null)"
    read -r kind map line <<<"$eleccion"
    if [[ -n "$kind" && -n "$map" ]]; then
        # The shader speeds are the same three steps as the fallback's.
        case "$speed" in
            fast) contagio_ms=1260; perfil_ms=1400 ;;
            slow) contagio_ms=2880; perfil_ms=3200 ;;
            *) contagio_ms=1800; perfil_ms=2000 ;;
        esac
        "$qs_bin" ipc call wallfx tune msContagio "$contagio_ms" >/dev/null 2>&1
        "$qs_bin" ipc call wallfx tune msPerfil "$perfil_ms" >/dev/null 2>&1
        if [[ "$("$qs_bin" ipc call wallfx play "$old" "$path" "$kind" "$map" "${line:-$map}" 2>/dev/null)" == "ok" ]]; then
            exit 0
        fi
    fi
fi

# No shell effect: the normal script (awww, videos, posters, random).
exec "$here/wallpaper-set.sh" "$path" "$type" "$speed"
