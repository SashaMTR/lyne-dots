#!/bin/sh
# Lyne audio effects: a PipeWire filter-chain sink with a five-band output
# equalizer and a source with a high-pass and three-band microphone EQ.
#
# The values live in the shell's state.json; Quickshell calls "apply" when
# one of them changes. The hardware devices and their volumes are never
# touched: the filters only become the default sink/source, and the previous
# defaults are restored when the effect is turned off.
#
# Usage: audiofx.sh [apply|status|stop]

set -u

state="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/state.json"
runtime="${XDG_RUNTIME_DIR:-/tmp}"
conf="$runtime/lyne-audio-fx.conf"
log="$runtime/lyne-audio-fx.log"
prev_sink_file="$runtime/lyne-audio-fx.sink"
prev_source_file="$runtime/lyne-audio-fx.source"
unit="lyne-audio-fx.service"

jqr() {
    jq -r "$1" "$state" 2>/dev/null
}

eq=$(jqr '.audio.fx.eq // false')
mic=$(jqr '.audio.fx.mic // false')
noise=$(jqr '.audio.fx.noise // false')
eq_low=$(jqr '.audio.fx.eqLow // 0')
eq_low_mid=$(jqr '.audio.fx.eqLowMid // 0')
eq_mid=$(jqr '.audio.fx.eqMid // 0')
eq_high_mid=$(jqr '.audio.fx.eqHighMid // 0')
eq_high=$(jqr '.audio.fx.eqHigh // 0')
mic_hp=$(jqr '.audio.fx.micHighpass // 100')
mic_low=$(jqr '.audio.fx.micLow // 0')
mic_mid=$(jqr '.audio.fx.micMid // 0')
mic_high=$(jqr '.audio.fx.micHigh // 0')

rnnoise_path=""
for path in /usr/lib/ladspa/librnnoise_ladspa.so /usr/lib64/ladspa/librnnoise_ladspa.so; do
    [ -f "$path" ] && rnnoise_path="$path"
done

noise_node=""
noise_link=""
if [ "$noise" = "true" ] && [ -n "$rnnoise_path" ]; then
    noise_node='{ type = ladspa name = rnnoise plugin = "librnnoise_ladspa" label = "noise_suppressor_stereo" control = { "VAD Threshold (%)" = 50.0 } }'
    noise_link='{ output = "rnnoise:Out" input = "hp:In" }'
fi

default_sink=$(pactl get-default-sink 2>/dev/null)
if [ -z "$default_sink" ] || [ "$default_sink" = "lyne_eq_sink" ]; then
    default_sink=$(cat "$prev_sink_file" 2>/dev/null)
fi
if [ -z "$default_sink" ] || [ "$default_sink" = "lyne_eq_sink" ]; then
    default_sink=$(pactl list short sinks 2>/dev/null | awk '$2 != "lyne_eq_sink" { print $2; exit }')
fi

default_source=$(pactl get-default-source 2>/dev/null)
if [ -z "$default_source" ] || [ "$default_source" = "lyne_mic" ]; then
    default_source=$(cat "$prev_source_file" 2>/dev/null)
fi
if [ -z "$default_source" ] || [ "$default_source" = "lyne_mic" ]; then
    default_source=$(pactl list short sources 2>/dev/null | awk '$2 != "lyne_mic" && $2 !~ /monitor$/ { print $2; exit }')
fi

write_conf() {
    cat >"$conf" <<EOF
context.modules = [
    { name = libpipewire-module-rt flags = [ ifexists nofail ] }
    { name = libpipewire-module-protocol-native }
    { name = libpipewire-module-client-node }
    { name = libpipewire-module-adapter }
    { name = libpipewire-module-filter-chain
        args = {
            node.description = "Lyne Equalizer"
            media.name = "Lyne Equalizer"
            filter.graph = {
                nodes = [
                    { type = builtin name = low label = bq_lowshelf control = { "Freq" = 80.0 "Q" = 0.7 "Gain" = $eq_low } }
                    { type = builtin name = low_mid label = bq_peaking control = { "Freq" = 250.0 "Q" = 1.0 "Gain" = $eq_low_mid } }
                    { type = builtin name = mid label = bq_peaking control = { "Freq" = 1000.0 "Q" = 1.0 "Gain" = $eq_mid } }
                    { type = builtin name = high_mid label = bq_peaking control = { "Freq" = 4000.0 "Q" = 1.0 "Gain" = $eq_high_mid } }
                    { type = builtin name = high label = bq_highshelf control = { "Freq" = 12000.0 "Q" = 0.7 "Gain" = $eq_high } }
                ]
                links = [
                    { output = "low:Out" input = "low_mid:In" }
                    { output = "low_mid:Out" input = "mid:In" }
                    { output = "mid:Out" input = "high_mid:In" }
                    { output = "high_mid:Out" input = "high:In" }
                ]
            }
            audio.channels = 2
            audio.position = [ FL FR ]
            capture.props = {
                node.name = "lyne_eq_sink"
                node.description = "Lyne Equalizer"
                media.class = Audio/Sink
            }
            playback.props = {
                node.name = "lyne_eq_output"
                node.passive = true
                ${default_sink:+node.target = "$default_sink"}
            }
        }
    }
    { name = libpipewire-module-filter-chain
        args = {
            node.description = "Lyne Microphone"
            media.name = "Lyne Microphone"
            filter.graph = {
                nodes = [
                    $noise_node
                    { type = builtin name = hp label = bq_highpass control = { "Freq" = $mic_hp "Q" = 0.7 } }
                    { type = builtin name = low label = bq_peaking control = { "Freq" = 200.0 "Q" = 1.0 "Gain" = $mic_low } }
                    { type = builtin name = mid label = bq_peaking control = { "Freq" = 1200.0 "Q" = 1.0 "Gain" = $mic_mid } }
                    { type = builtin name = high label = bq_peaking control = { "Freq" = 4000.0 "Q" = 1.0 "Gain" = $mic_high } }
                ]
                links = [
                    $noise_link
                    { output = "hp:Out" input = "low:In" }
                    { output = "low:Out" input = "mid:In" }
                    { output = "mid:Out" input = "high:In" }
                ]
            }
            audio.channels = 2
            audio.position = [ FL FR ]
            capture.props = {
                node.name = "lyne_mic_input"
                node.passive = true
                ${default_source:+node.target = "$default_source"}
            }
            playback.props = {
                node.name = "lyne_mic"
                node.description = "Lyne Microphone"
                media.class = Audio/Source
            }
        }
    }
]
EOF
}

start_filters() {
    systemctl --user stop "$unit" >/dev/null 2>&1
    systemctl --user reset-failed "$unit" >/dev/null 2>&1
    if ! systemd-run --user --collect --unit=lyne-audio-fx --description="Lyne audio effects" pipewire -c "$conf" >/dev/null 2>&1; then
        echo "can't start the filter chain" >>"$log"
        return 1
    fi
    i=0
    while [ "$i" -lt 40 ]; do
        if pactl list short sinks 2>/dev/null | awk '{ print $2 }' | grep -qx 'lyne_eq_sink' &&
            pactl list short sources 2>/dev/null | awk '{ print $2 }' | grep -qx 'lyne_mic'; then
            return 0
        fi
        i=$((i + 1))
        sleep 0.1
    done
    echo "the filter nodes did not appear" >>"$log"
    return 1
}

move_sink_inputs() {
    target="$1"
    [ -n "$target" ] || return
    pactl list short sink-inputs 2>/dev/null | awk '{ print $1 }' | while read -r id; do
        [ -n "$id" ] && pactl move-sink-input "$id" "$target" >/dev/null 2>&1
    done
}

restore_sink() {
    current=$(pactl get-default-sink 2>/dev/null)
    [ "$current" = "lyne_eq_sink" ] || return 0
    saved=$(cat "$prev_sink_file" 2>/dev/null)
    if [ -z "$saved" ] || ! pactl list short sinks 2>/dev/null | awk '{ print $2 }' | grep -qx "$saved"; then
        saved=$(pactl list short sinks 2>/dev/null | awk '$2 != "lyne_eq_sink" { print $2; exit }')
    fi
    [ -n "$saved" ] || return
    pactl set-default-sink "$saved" >/dev/null 2>&1
    move_sink_inputs "$saved"
}

restore_source() {
    current=$(pactl get-default-source 2>/dev/null)
    [ "$current" = "lyne_mic" ] || return 0
    saved=$(cat "$prev_source_file" 2>/dev/null)
    if [ -z "$saved" ] || ! pactl list short sources 2>/dev/null | awk '{ print $2 }' | grep -qx "$saved"; then
        saved=$(pactl list short sources 2>/dev/null | awk '$2 != "lyne_mic" && $2 !~ /monitor$/ { print $2; exit }')
    fi
    [ -n "$saved" ] || return
    pactl set-default-source "$saved" >/dev/null 2>&1
}

case "${1:-apply}" in
apply)
    mkdir -p "$runtime"
    if [ "$eq" != "true" ] && [ "$mic" != "true" ]; then
        restore_sink
        restore_source
        systemctl --user stop "$unit" >/dev/null 2>&1
        exit 0
    fi
    write_conf
    start_filters || exit 1

    if [ "$eq" = "true" ]; then
        current=$(pactl get-default-sink 2>/dev/null)
        if [ -n "$current" ] && [ "$current" != "lyne_eq_sink" ]; then
            printf '%s\n' "$current" >"$prev_sink_file"
        fi
        pactl set-default-sink lyne_eq_sink >/dev/null 2>&1
        move_sink_inputs lyne_eq_sink
    else
        restore_sink
    fi

    if [ "$mic" = "true" ]; then
        current=$(pactl get-default-source 2>/dev/null)
        if [ -n "$current" ] && [ "$current" != "lyne_mic" ]; then
            printf '%s\n' "$current" >"$prev_source_file"
        fi
        pactl set-default-source lyne_mic >/dev/null 2>&1
    else
        restore_source
    fi
    ;;
status)
    echo "eq=$(jqr '.audio.fx.eq // false') mic=$(jqr '.audio.fx.mic // false')"
    pactl get-default-sink 2>/dev/null
    pactl get-default-source 2>/dev/null
    systemctl --user is-active "$unit" 2>/dev/null
    ;;
stop)
    restore_sink
    restore_source
    systemctl --user stop "$unit" >/dev/null 2>&1
    ;;
esac
