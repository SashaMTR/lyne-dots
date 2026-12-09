#!/usr/bin/env bash
# gpu-screen-recorder wrapper for the shell: one recording at a time, with
# the PID and output path kept in the user runtime dir so the service can
# reattach after a Quickshell reload.
set -u

state_dir="${XDG_RUNTIME_DIR:-/tmp}/lyne-recorder"
state_json="$HOME/.config/quickshell/state.json"
pidfile="$state_dir/pid"
pathfile="$state_dir/path"
startfile="$state_dir/started"
logfile="$state_dir/log"
mkdir -p "$state_dir"

usage() {
    echo "usage: recorder.sh start [screen|region [WxH+X+Y]] | stop | status | toggle" >&2
}

jget() {
    jq -r "$1 // empty" "$state_json" 2>/dev/null || true
}

is_recording() {
    [ -f "$pidfile" ] || return 1
    local pid
    pid=$(cat "$pidfile" 2>/dev/null || true)
    [ -n "$pid" ] || return 1
    kill -0 "$pid" 2>/dev/null || return 1
    # A recycled PID is not our recorder
    grep -q "gpu-screen-recorder" "/proc/$pid/cmdline" 2>/dev/null
}

cleanup() {
    rm -f "$pidfile" "$pathfile" "$startfile"
}

status() {
    if is_recording; then
        local started elapsed
        started=$(cat "$startfile" 2>/dev/null || echo 0)
        elapsed=$(( ($(date +%s%3N) - started) / 1000 ))
        echo "recording=1"
        echo "path=$(cat "$pathfile" 2>/dev/null || true)"
        echo "started=$started"
        echo "elapsed=$elapsed"
    else
        echo "recording=0"
    fi
}

start() {
    local mode="${1:-screen}"
    local region="${2:-}"
    if is_recording; then
        status
        exit 10
    fi
    # The replay buffer cannot share the capture with a normal recording
    if [ -f "$state_dir/replay.pid" ]; then
        local rpid
        rpid=$(cat "$state_dir/replay.pid" 2>/dev/null || true)
        if [ -n "$rpid" ] && kill -0 "$rpid" 2>/dev/null; then
            gsr-cli -ipc "$state_dir/replay.sock" stop >/dev/null 2>&1 || kill -INT "$rpid" 2>/dev/null || true
            for _ in $(seq 1 20); do
                kill -0 "$rpid" 2>/dev/null || break
                sleep 0.1
            done
            kill -TERM "$rpid" 2>/dev/null || true
        fi
        rm -f "$state_dir/replay.pid" "$state_dir/replay.sock"
    fi
    cleanup

    local dir="${LYNE_RECORDER_DIR:-$(jget '.recorder.folder')}"
    [ -n "$dir" ] || dir="$HOME/Vidéos/Enregistrements"
    case "$dir" in
        ~/*) dir="$HOME/${dir#~/}" ;;
    esac
    mkdir -p "$dir" || exit 1
    local file="$dir/Enregistrement_$(date +%Y-%m-%d_%H-%M-%S).mp4"
    local fps="${LYNE_RECORDER_FPS:-$(jget '.recorder.fps')}"
    [ -n "$fps" ] || fps=60
    local audio_choice="${LYNE_RECORDER_AUDIO:-$(jget '.recorder.audio')}"
    local audio=""
    case "$audio_choice" in
        none) audio="" ;;
        output) audio="default_output" ;;
        mic) audio="default_input" ;;
        both|*) audio="default_output|default_input" ;;
    esac
    local quality="${LYNE_RECORDER_QUALITY:-$(jget '.recorder.quality')}"
    [ -n "$quality" ] || quality=high
    local cursor="no"
    [ "$(jget '.recorder.cursor')" != "false" ] && cursor="yes"
    local codec="${LYNE_RECORDER_CODEC:-$(jget '.recorder.codec')}"
    [ -n "$codec" ] || codec=auto

    local -a args
    if [ "$mode" = "region" ]; then
        if [ -z "$region" ]; then
            echo "recording=0"
            echo "error=no region selected"
            exit 2
        fi
        args=(-w region -region "$region" -c mp4 -f "$fps" -q "$quality" -cursor "$cursor")
    elif [ "$mode" = "screen" ]; then
        args=(-w screen -c mp4 -f "$fps" -q "$quality" -cursor "$cursor")
    else
        usage
        exit 2
    fi
    [ -n "$audio" ] && args+=(-a "$audio")
    [ "$codec" != "auto" ] && args+=(-k "$codec")
    args+=(-o "$file")

    setsid gpu-screen-recorder "${args[@]}" >"$logfile" 2>&1 &
    local pid=$!
    echo "$pid" >"$pidfile"
    echo "$file" >"$pathfile"
    date +%s%3N >"$startfile"

    sleep 0.6
    if ! kill -0 "$pid" 2>/dev/null; then
        echo "recording=0"
        echo "error=$(tail -n 1 "$logfile" 2>/dev/null | sed 's/^/recorder: /')"
        tail -n 5 "$logfile" >&2
        cleanup
        exit 1
    fi
    status
}

stop() {
    if ! is_recording; then
        cleanup
        echo "recording=0"
        return 0
    fi
    local pid
    pid=$(cat "$pidfile")
    kill -INT "$pid" 2>/dev/null || true
    # gpu-screen-recorder needs a moment to finish the MP4
    for _ in $(seq 1 50); do
        kill -0 "$pid" 2>/dev/null || break
        sleep 0.2
    done
    if kill -0 "$pid" 2>/dev/null; then
        kill -TERM "$pid" 2>/dev/null || true
    fi
    wait "$pid" 2>/dev/null || true
    echo "recording=0"
    cleanup
}

case "${1:-}" in
    start)
        shift || true
        start "${1:-screen}" "${2:-}"
        ;;
    stop)
        stop
        ;;
    status)
        status
        ;;
    toggle)
        if is_recording; then stop; else start screen; fi
        ;;
    *)
        usage
        exit 2
        ;;
esac
