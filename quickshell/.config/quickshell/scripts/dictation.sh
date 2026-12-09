#!/usr/bin/env bash
# Dictation: record from the same echo-cancelled microphone as Jarvis, stop on
# the second press, transcribe with the local Whisper model and insert the text.
set -uo pipefail

state_dir="${XDG_RUNTIME_DIR:-/tmp}/lyne-dictation"
mkdir -p "$state_dir"
pidfile="$state_dir/pid"
wav="$state_dir/recording.wav"
txt="$state_dir/transcript"
statfile="$state_dir/state"
logfile="$state_dir/log"

state_json="$HOME/.config/quickshell/state.json"
json() {
    jq -r "$1 // empty" "$state_json" 2>/dev/null || true
}

model="$(json '.dictation.model')"
[ -n "$model" ] || model=small
language="$(json '.dictation.language')"
[ -n "$language" ] || language=fr
insert="$(json '.dictation.insert')"
[ -n "$insert" ] || insert=type

model_path="$HOME/.local/share/whisper/ggml-$model.bin"
if [ ! -f "$model_path" ]; then
    for candidate in small base; do
        if [ -f "$HOME/.local/share/whisper/ggml-$candidate.bin" ]; then
            model="$candidate"
            model_path="$HOME/.local/share/whisper/ggml-$candidate.bin"
            break
        fi
    done
fi

notify() {
    notify-send -a Dictation "$1" "${2:-}" 2>/dev/null || true
}

voice_state() {
    if [ -x /usr/local/bin/voice-state ]; then
        /usr/local/bin/voice-state "$1" "${2:-}" 2>/dev/null || true
    fi
}

is_recording() {
    [ -f "$pidfile" ] || return 1
    local pid
    pid=$(cat "$pidfile" 2>/dev/null || true)
    [ -n "$pid" ] || return 1
    kill -0 "$pid" 2>/dev/null || return 1
    grep -q arecord "/proc/$pid/cmdline" 2>/dev/null
}

choose_source() {
    local src
    src=$(pactl list short sources 2>/dev/null | awk '$2 == "jarvis_ec" { print $2; exit }')
    if [ -z "$src" ]; then
        src=$(pactl get-default-source 2>/dev/null || true)
    fi
    printf '%s' "$src"
}

start() {
    if is_recording; then
        status
        return 0
    fi
    if [ ! -f "$model_path" ]; then
        notify "Dictation" "Whisper model '$model' is missing"
        echo "recording=0"
        echo "state=error"
        return 1
    fi
    rm -f "$wav" "$txt.txt" "$pidfile"
    local src
    src=$(choose_source)
    if [ -n "$src" ]; then
        PULSE_SOURCE="$src" arecord -D pulse -f S16_LE -r 16000 -c 1 "$wav" >"$logfile" 2>&1 &
    else
        arecord -D default -f S16_LE -r 16000 -c 1 "$wav" >"$logfile" 2>&1 &
    fi
    local pid=$!
    echo "$pid" >"$pidfile"
    echo recording >"$statfile"
    sleep 0.2
    if ! kill -0 "$pid" 2>/dev/null; then
        rm -f "$pidfile"
        notify "Dictation" "Microphone unavailable"
        echo "recording=0"
        echo "state=error"
        return 1
    fi
    notify "Dictation" "Listening… press Super+Alt+D again to stop"
    voice_state listening "Dictation…"
    echo "recording=1"
    echo "state=recording"
}

stop() {
    if ! is_recording; then
        status
        return 0
    fi
    local pid
    pid=$(cat "$pidfile")
    kill -INT "$pid" 2>/dev/null || true
    for _ in $(seq 1 60); do
        kill -0 "$pid" 2>/dev/null || break
        sleep 0.1
    done
    kill -TERM "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
    rm -f "$pidfile"
    echo transcribing >"$statfile"
    voice_state thinking "Transcribing…"
    notify "Dictation" "Transcribing…"
    echo "recording=0"
    echo "state=transcribing"

    if [ ! -s "$wav" ]; then
        echo idle >"$statfile"
        voice_state idle ""
        notify "Dictation" "Nothing recorded"
        return 0
    fi
    whisper-cli -m "$model_path" -f "$wav" -l "$language" -otxt -of "$txt" -nt -np -t 6 -ng >/dev/null 2>&1 || true
    local text
    text=$(cat "$txt.txt" 2>/dev/null || true)
    rm -f "$wav" "$txt.txt" "$statfile"
    text=$(printf '%s' "$text" | tr '\n' ' ' | sed 's/  */ /g; s/^ *//; s/ *$//')
    case "$text" in
        ""|"..."|"["*"]"|*"Sous-titres réalisés par la communauté d'Amara.org"*|*"Merci d'avoir regardé"*|*"Merci d'avoir regardée"*|*"Thank you for watching"*)
            text=""
            ;;
    esac
    if [ -z "$text" ]; then
        echo idle >"$statfile"
        voice_state idle ""
        notify "Dictation" "Nothing heard"
        return 0
    fi
    if [ "$insert" = "clipboard" ] || ! command -v wtype >/dev/null 2>&1; then
        if command -v wl-copy >/dev/null 2>&1; then
            printf '%s' "$text" | wl-copy
            notify "Dictation" "Copied to the clipboard"
        else
            notify "Dictation" "Clipboard tool unavailable"
        fi
    else
        wtype -- "$text" >/dev/null 2>&1 || {
            if command -v wl-copy >/dev/null 2>&1; then
                printf '%s' "$text" | wl-copy
            fi
        }
        notify "Dictation" "Text inserted"
    fi
    echo idle >"$statfile"
    voice_state idle ""
    echo "recording=0"
    echo "state=idle"
}

status() {
    if is_recording; then
        echo "recording=1"
        echo "state=recording"
    else
        echo "recording=0"
        echo "state=$(cat "$statfile" 2>/dev/null || echo idle)"
    fi
}

case "${1:-toggle}" in
    start) start ;;
    stop) stop ;;
    toggle) if is_recording; then stop; else start; fi ;;
    status) status ;;
    *)
        echo "usage: dictation.sh start|stop|toggle|status" >&2
        exit 2
        ;;
esac
