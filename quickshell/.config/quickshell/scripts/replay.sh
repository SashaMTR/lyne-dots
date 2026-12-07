#!/usr/bin/env bash
# Instant replay (ShadowPlay-style) through gpu-screen-recorder. The buffer
# lives in RAM and only writes a file when asked. Commands:
#   start | stop | status | save [seconds] | toggle
set -u

state_dir="${XDG_RUNTIME_DIR:-/tmp}/lyne-recorder"
pidfile="$state_dir/replay.pid"
sock="$state_dir/replay.sock"
logfile="$state_dir/replay.log"
mkdir -p "$state_dir"

is_replay() {
    [ -f "$pidfile" ] || return 1
    local pid
    pid=$(cat "$pidfile" 2>/dev/null || true)
    [ -n "$pid" ] || return 1
    kill -0 "$pid" 2>/dev/null || return 1
    grep -q "gpu-screen-recorder" "/proc/$pid/cmdline" 2>/dev/null
}

is_recording() {
    [ -f "$state_dir/pid" ] || return 1
    local pid
    pid=$(cat "$state_dir/pid" 2>/dev/null || true)
    [ -n "$pid" ] || return 1
    kill -0 "$pid" 2>/dev/null || return 1
    grep -q "gpu-screen-recorder" "/proc/$pid/cmdline" 2>/dev/null
}

cleanup() {
    rm -f "$pidfile" "$sock"
}

status() {
    if is_replay; then
        echo "active=1"
        echo "pid=$(cat "$pidfile")"
        echo "dir=${LYNE_RECORDER_DIR:-$HOME/Vidéos/Enregistrements}"
    else
        echo "active=0"
    fi
}

start() {
    if is_recording; then
        echo "active=0"
        echo "error=a normal recording is running"
        exit 12
    fi
    if is_replay; then
        status
        return 0
    fi
    cleanup
    local dir="${LYNE_RECORDER_DIR:-$HOME/Vidéos/Enregistrements}"
    mkdir -p "$dir" || exit 1
    local seconds="${LYNE_REPLAY_SECONDS:-30}"
    local fps="${LYNE_RECORDER_FPS:-60}"
    local audio="${LYNE_REPLAY_AUDIO:-default_output}"
    setsid gpu-screen-recorder -w screen -c mp4 -f "$fps" -a "$audio" -q high -r "$seconds" -replay-storage ram -restart-replay-on-save no -ipc "$sock" -o "$dir" >"$logfile" 2>&1 &
    local pid=$!
    echo "$pid" >"$pidfile"
    sleep 0.6
    if ! kill -0 "$pid" 2>/dev/null; then
        echo "active=0"
        echo "error=$(tail -n 1 "$logfile" 2>/dev/null | sed 's/^/replay: /')"
        cleanup
        exit 1
    fi
    status
}

stop() {
    if ! is_replay; then
        cleanup
        echo "active=0"
        return 0
    fi
    gsr-cli -ipc "$sock" stop >/dev/null 2>&1 || true
    local pid
    pid=$(cat "$pidfile")
    for _ in $(seq 1 30); do
        kill -0 "$pid" 2>/dev/null || break
        sleep 0.1
    done
    kill -TERM "$pid" 2>/dev/null || true
    cleanup
    echo "active=0"
}

save() {
    if ! is_replay; then
        echo "active=0"
        echo "error=replay buffer is not running"
        exit 1
    fi
    local seconds="${1:-}"
    local out
    if [ -n "$seconds" ]; then
        out=$(gsr-cli -ipc "$sock" save-replay "$seconds" 2>&1)
    else
        out=$(gsr-cli -ipc "$sock" save-replay 2>&1)
    fi
    echo "active=1"
    echo "path=$out"
}

case "${1:-}" in
    start) start ;;
    stop) stop ;;
    status) status ;;
    save) shift || true; save "${1:-}" ;;
    toggle) if is_replay; then stop; else start; fi ;;
    *) echo "usage: replay.sh start|stop|status|save [seconds]|toggle" >&2; exit 2 ;;
esac
