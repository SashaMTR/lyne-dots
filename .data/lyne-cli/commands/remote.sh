# lyne remote - Control the shell from another device over SSH
#
# On the desktop:    lyne remote qr
# From a phone/PC:   ssh user@192.168.1.x -t lyne remote
#
# SSH is already enabled and UFW allows port 22 from the LAN.
# Authentication is key-only: add the phone's public key with
# lyne remote authorize 'ssh-ed25519 ...' (or Settings > Remote).

remote_ip() {
    ip -4 -o addr show scope global 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -n 1
}

remote_user() {
    id -un
}

remote_ssh() {
    printf 'ssh %s@%s -t %s remote\n' "$(remote_user)" "$(remote_ip)" "$HOME/.local/bin/lyne"
}

remote_qr() {
    local target
    target="ssh://$(remote_user)@$(remote_ip)"
    if [[ -t 1 ]] && command -v qrencode >/dev/null; then
        qrencode -t ANSIUTF8 -- "$target"
    fi
    echo ""
    echo "Open: $target"
    echo "Then run:"
    remote_ssh
}

hypr_global() {
    hyprctl dispatch "hl.dsp.global(\"quickshell:$1\")" >/dev/null 2>&1
}

remote_status() {
    local qs theme current media volume battery pair
    qs=$(pgrep -x quickshell >/dev/null && echo running || echo stopped)
    theme=$(jq -r '.theme.scheme // "?"' "$HOME/.config/quickshell/state.json" 2>/dev/null)
    current=$(jq -r '.wallpaper.current // ""' "$HOME/.config/quickshell/state.json" 2>/dev/null)
    media=$(playerctl metadata --format '{{artist}} — {{title}}' 2>/dev/null | head -n 1)
    volume=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | awk '{printf "%d%%", $2 * 100}')
    battery=$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null)
    pair=$(jq -r '.wallpaper.dayNight.enabled // false' "$HOME/.config/quickshell/state.json" 2>/dev/null)
    echo "Host:     $(hostname)"
    echo "Address:  $(remote_user)@$(remote_ip)"
    echo "Shell:    $qs"
    echo "Theme:    $theme"
    echo "Wallpaper: $(basename "$current" 2>/dev/null)"
    echo "Day/night pair: $pair"
    echo "Media:    ${media:-nothing}"
    echo "Volume:   ${volume:-?}"
    echo "Battery:  ${battery:-?}%"
    echo ""
    echo "SSH:      $(remote_ssh)"
}

remote_authorize() {
    local key="$1"
    if [[ -z "$key" ]]; then
        read -r -p "Paste the public key: " key
    fi
    if [[ -z "$key" ]]; then
        echo "Usage: lyne remote authorize 'ssh-ed25519 AAAA... comment'" >&2
        return 1
    fi
    if [[ "$key" != ssh-* && "$key" != ecdsa-* && "$key" != sk-* ]]; then
        echo "That does not look like an SSH public key." >&2
        return 1
    fi
    mkdir -p "$HOME/.ssh"
    chmod 700 "$HOME/.ssh"
    printf '%s\n' "$key" >> "$HOME/.ssh/authorized_keys"
    chmod 600 "$HOME/.ssh/authorized_keys"
    echo "Key added to ~/.ssh/authorized_keys"
}

remote_workspace_menu() {
    local choice
    choice=$(whiptail --title "Workspace" --menu "Focus a workspace" 18 50 10 \
        1 "Workspace 1" 2 "Workspace 2" 3 "Workspace 3" 4 "Workspace 4" 5 "Workspace 5" \
        6 "Workspace 6" 7 "Workspace 7" 8 "Workspace 8" 9 "Workspace 9" 10 "Workspace 10" \
        3>&1 1>&2 2>&3) || return 0
    hyprctl dispatch "hl.dsp.focus({ workspace = $choice })" >/dev/null 2>&1
}

remote_layout_menu() {
    local choice
    choice=$(whiptail --title "Layout" --menu "Apply a layout preset" 18 50 8 \
        minimal "Minimal" island "Island" dock "Dock" amoled "AMOLED" work "Work" rail "Rail" \
        3>&1 1>&2 2>&3) || return 0
    qs ipc call layouts apply "$choice" >/dev/null 2>&1
}

remote_theme_menu() {
    local choice
    choice=$(whiptail --title "Theme" --menu "Color scheme" 14 40 4 \
        dark "Dark" light "Light" \
        3>&1 1>&2 2>&3) || return 0
    qs ipc call theme scheme "$choice" >/dev/null 2>&1
}

remote_gui_pidfile() {
    printf '%s/lyne-remote-gui.pid' "${XDG_RUNTIME_DIR:-/tmp}"
}

remote_gui_urlfile() {
    printf '%s/lyne-remote-gui.url' "${XDG_RUNTIME_DIR:-/tmp}"
}

remote_gui_stop() {
    local pidfile pid
    pidfile=$(remote_gui_pidfile)
    if [[ -f "$pidfile" ]]; then
        pid=$(cat "$pidfile" 2>/dev/null || true)
        [[ -n "$pid" ]] && kill "$pid" 2>/dev/null || true
        rm -f "$pidfile" "$(remote_gui_urlfile)"
        echo "Remote GUI stopped."
    else
        echo "Remote GUI is not running."
    fi
}

remote_gui_status() {
    local pidfile pid
    pidfile=$(remote_gui_pidfile)
    if [[ -f "$pidfile" ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
        echo "Remote GUI: $(cat "$(remote_gui_urlfile)" 2>/dev/null)"
        echo "PID: $(cat "$pidfile")"
    else
        echo "Remote GUI is not running."
    fi
}

remote_gui() {
    local pidfile urlfile token port ip url
    pidfile=$(remote_gui_pidfile)
    urlfile=$(remote_gui_urlfile)
    port=8787
    if [[ -f "$pidfile" ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
        echo "Remote GUI already running: $(cat "$urlfile" 2>/dev/null)"
        return 0
    fi
    if ! command -v python3 >/dev/null; then
        echo "python3 is required for the remote GUI." >&2
        return 1
    fi
    # Restrict the port to the LAN; the token is the second lock.
    if command -v ufw >/dev/null && ! sudo -n ufw status 2>/dev/null | grep -q '8787'; then
        sudo -n ufw allow from 192.168.1.0/24 to any port "$port" proto tcp comment 'Lyne remote GUI' >/dev/null 2>&1 || true
    fi
    token=$(python3 -c 'import secrets; print(secrets.token_hex(16))')
    mkdir -p "$HOME/.cache"
    setsid python3 "$DOTS_DIR/.data/lyne-cli/lib/remote-gui.py" --port "$port" --token "$token" </dev/null >>"$HOME/.cache/lyne-remote-gui.log" 2>&1 &
    echo $! > "$pidfile"
    sleep 0.8
    if ! kill -0 "$(cat "$pidfile")" 2>/dev/null; then
        echo "The remote GUI failed to start:" >&2
        tail -n 20 "$HOME/.cache/lyne-remote-gui.log" >&2
        rm -f "$pidfile"
        return 1
    fi
    ip=$(remote_ip)
    url="http://$ip:$port/?t=$token"
    printf '%s' "$url" > "$urlfile"
    echo "Remote GUI: $url"
    echo "From the same LAN, open it on a phone or another PC."
    if [[ -t 1 ]] && command -v qrencode >/dev/null; then
        qrencode -t ANSIUTF8 -- "$url"
    fi
    echo "Stop with: lyne remote gui-stop"
}

remote_desktop_web() {
    printf '%s/.local/share/lyne-remote/novnc' "$HOME"
}

remote_desktop_pidfile() {
    printf '%s/lyne-remote-desktop.pid' "${XDG_RUNTIME_DIR:-/tmp}"
}

remote_desktop_urlfile() {
    printf '%s/lyne-remote-desktop.url' "${XDG_RUNTIME_DIR:-/tmp}"
}

remote_desktop_wayvnc_pidfile() {
    printf '%s/lyne-remote-wayvnc.pid' "${XDG_RUNTIME_DIR:-/tmp}"
}

remote_desktop_stop() {
    local pidfile wpidfile pid
    pidfile=$(remote_desktop_pidfile)
    wpidfile=$(remote_desktop_wayvnc_pidfile)
    if [[ -f "$pidfile" ]]; then
        pid=$(cat "$pidfile" 2>/dev/null || true)
        [[ -n "$pid" ]] && kill "$pid" 2>/dev/null || true
        rm -f "$pidfile" "$(remote_desktop_urlfile)"
    fi
    if [[ -f "$wpidfile" ]]; then
        pid=$(cat "$wpidfile" 2>/dev/null || true)
        [[ -n "$pid" ]] && kill "$pid" 2>/dev/null || true
        rm -f "$wpidfile"
    fi
    echo "Remote desktop stopped."
}

remote_desktop_status() {
    local pidfile wpidfile
    pidfile=$(remote_desktop_pidfile)
    wpidfile=$(remote_desktop_wayvnc_pidfile)
    if [[ -f "$pidfile" ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
        echo "Remote desktop: $(cat "$(remote_desktop_urlfile)" 2>/dev/null)"
        echo "Proxy PID: $(cat "$pidfile")"
        [[ -f "$wpidfile" ]] && echo "wayvnc PID: $(cat "$wpidfile")"
    else
        echo "Remote desktop is not running."
    fi
}

remote_desktop() {
    local web pidfile urlfile wpidfile token ip url port
    web=$(remote_desktop_web)
    pidfile=$(remote_desktop_pidfile)
    urlfile=$(remote_desktop_urlfile)
    wpidfile=$(remote_desktop_wayvnc_pidfile)
    if [[ -f "$pidfile" ]] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
        if pgrep -f 'wayvnc 127.0.0.1:5900' >/dev/null; then
            echo "Remote desktop already running: $(cat "$urlfile" 2>/dev/null)"
            return 0
        fi
        # The proxy is alive but the screen server died: restart both.
        remote_desktop_stop >/dev/null
    fi
    if ! command -v wayvnc >/dev/null; then
        echo "wayvnc is required: sudo pacman -S wayvnc" >&2
        return 1
    fi
    if [[ ! -f "$web/vnc.html" ]]; then
        mkdir -p "$(dirname "$web")"
        echo "Downloading noVNC into $web..."
        git clone --depth 1 https://github.com/novnc/noVNC.git "$web" >/dev/null 2>&1 || {
            echo "Could not download noVNC." >&2
            return 1
        }
    fi
    # wayvnc only listens on localhost; the proxy is the LAN door.
    local kb
    kb=$(localectl status 2>/dev/null | awk -F: '/X11 Layout/{gsub(/ /,"",$2); split($2,a,","); print a[1]}')
    kb=${kb:-fr}
    if ! pgrep -f 'wayvnc 127.0.0.1:5900' >/dev/null; then
        setsid wayvnc 127.0.0.1:5900 -k "$kb" -r -f 30 </dev/null >>"$HOME/.cache/lyne-remote-wayvnc.log" 2>&1 &
        echo $! > "$wpidfile"
        sleep 0.8
        if ! pgrep -f 'wayvnc 127.0.0.1:5900' >/dev/null; then
            echo "wayvnc failed to start:" >&2
            tail -n 20 "$HOME/.cache/lyne-remote-wayvnc.log" >&2
            return 1
        fi
    else
        pgrep -f 'wayvnc 127.0.0.1:5900' | head -n 1 > "$wpidfile"
    fi
    if command -v ufw >/dev/null; then
        for port in 8788 8789; do
            if ! sudo -n ufw status 2>/dev/null | grep -q "$port"; then
                sudo -n ufw allow from 192.168.1.0/24 to any port "$port" proto tcp comment 'Lyne remote desktop' >/dev/null 2>&1 || true
            fi
        done
    fi
    python3 "$DOTS_DIR/.data/lyne-cli/lib/remote-desktop-prepare.py" "$web" >/dev/null 2>&1 || true
    token=$(python3 -c 'import secrets; print(secrets.token_hex(16))')
    setsid python3 "$DOTS_DIR/.data/lyne-cli/lib/remote-desktop.py" --web "$web" --token "$token" </dev/null >>"$HOME/.cache/lyne-remote-desktop.log" 2>&1 &
    echo $! > "$pidfile"
    sleep 0.8
    if ! kill -0 "$(cat "$pidfile")" 2>/dev/null; then
        echo "Remote desktop proxy failed to start:" >&2
        tail -n 20 "$HOME/.cache/lyne-remote-desktop.log" >&2
        rm -f "$pidfile"
        return 1
    fi
    ip=$(remote_ip)
    url="http://$ip:8788/vnc.html?autoconnect=1&resize=scale&reconnect=1&layout=$kb&caps=super&host=$ip&port=8789&path=$token"
    printf '%s' "$url" > "$urlfile"
    echo "Remote desktop: $url"
    echo "Open it in a browser on the same LAN. It is the real Hyprland screen."
    echo "Stop with: lyne remote desktop-stop"
    if [[ -t 1 ]] && command -v qrencode >/dev/null; then
        qrencode -t ANSIUTF8 -- "$url"
    fi
}

remote_menu() {
    if ! command -v whiptail >/dev/null || [[ ! -t 0 || ! -t 1 ]]; then
        echo "No interactive terminal; use: lyne remote <action>"
        echo "Actions: status, qr, launcher, dashboard, qs, notifications, dnd,"
        echo "media-play, media-next, media-prev, vol-up, vol-down, mute,"
        echo "bright-up, bright-down, workspace N, ambient, screensaver, widgets,"
        echo "overview, switcher, theme-dark, theme-light, layout ID, settings PAGE,"
        echo "lock, power, screenshot, reload, daynight on|off."
        return 0
    fi
    local choice
    while true; do
        choice=$(whiptail --title "Lyne remote" --menu "$(hostname) · $(remote_user)@$(remote_ip)" 26 76 16 \
            status "Status" \
            launcher "Launcher" \
            dashboard "Dashboard" \
            qs "Quick Settings" \
            notifications "Notification history" \
            dnd "Do not disturb" \
            media "Play / pause" \
            next "Next track" \
            prev "Previous track" \
            volume "Volume" \
            brightness "Brightness" \
            workspaces "Workspaces" \
            ambient "Ambient now playing" \
            screensaver "Clock screensaver" \
            widgets "Arrange desktop widgets" \
            overview "Window overview" \
            switcher "Alt-Tab switcher" \
            theme "Theme dark / light" \
            layouts "Layout presets" \
            lock "Lock screen" \
            power "Power menu" \
            screenshot "Screenshot" \
            reload "Reload Quickshell" \
            qr "Connection QR" \
            quit "Quit" \
            3>&1 1>&2 2>&3) || break

        case "$choice" in
            status) whiptail --title "Status" --msgbox "$(remote_status)" 22 70 ;;
            launcher) qs ipc call launcher toggle >/dev/null 2>&1 ;;
            dashboard) qs ipc call dashboard toggle overview >/dev/null 2>&1 ;;
            qs) qs ipc call quicksettings toggle "" >/dev/null 2>&1 ;;
            notifications) qs ipc call notifications toggleWindow >/dev/null 2>&1 ;;
            dnd) qs ipc call notifications toggleDnd >/dev/null 2>&1 ;;
            media) playerctl play-pause 2>/dev/null ;;
            next) playerctl next 2>/dev/null ;;
            prev) playerctl previous 2>/dev/null ;;
            volume) whiptail --title "Volume" --menu "Volume" 16 40 4 up "Up" down "Down" mute "Mute" 3>&1 1>&2 2>&3 | while read -r v; do case "$v" in up) hypr_global volume_up ;; down) hypr_global volume_down ;; mute) hypr_global volume_mute ;; esac; done ;;
            brightness) whiptail --title "Brightness" --menu "Brightness" 16 40 3 up "Up" down "Down" 3>&1 1>&2 2>&3 | while read -r v; do case "$v" in up) hypr_global brightness_up ;; down) hypr_global brightness_down ;; esac; done ;;
            workspaces) remote_workspace_menu ;;
            ambient) qs ipc call ambient toggle >/dev/null 2>&1 ;;
            screensaver) qs ipc call screensaver toggle >/dev/null 2>&1 ;;
            widgets) qs ipc call desktopwidgets toggleEdit >/dev/null 2>&1 ;;
            overview) qs ipc call windowoverview toggle >/dev/null 2>&1 ;;
            switcher) qs ipc call windowswitcher toggle >/dev/null 2>&1 ;;
            theme) remote_theme_menu ;;
            layouts) remote_layout_menu ;;
            lock) qs ipc call lock lock >/dev/null 2>&1 ;;
            power) qs ipc call power toggle >/dev/null 2>&1 ;;
            screenshot) hypr_global take_screenshot ;;
            reload) "${DOTS_DIR}/local/.local/bin/lyne" reload >/dev/null 2>&1 ;;
            qr) whiptail --title "Connection" --msgbox "$(remote_ssh)" 14 70; remote_qr; read -r -p "Press Enter..." _ ;;
            quit) break ;;
        esac
    done
}

case "${1:-menu}" in
    menu) remote_menu ;;
    gui) remote_gui ;;
    desktop) remote_desktop ;;
    desktop-stop|desktop_stop) remote_desktop_stop ;;
    desktop-status|desktop_status) remote_desktop_status ;;
    gui-stop|gui_stop) remote_gui_stop ;;
    gui-status|gui_status) remote_gui_status ;;
    status) remote_status ;;
    qr) remote_qr ;;
    authorize) remote_authorize "$2" ;;
    launcher) qs ipc call launcher toggle >/dev/null 2>&1 ;;
    dashboard) qs ipc call dashboard toggle "${2:-overview}" >/dev/null 2>&1 ;;
    qs) qs ipc call quicksettings toggle "" >/dev/null 2>&1 ;;
    notifications) qs ipc call notifications toggleWindow >/dev/null 2>&1 ;;
    dnd) qs ipc call notifications toggleDnd >/dev/null 2>&1 ;;
    clear-notifications) qs ipc call notifications clear >/dev/null 2>&1 ;;
    media-play) playerctl play-pause 2>/dev/null ;;
    media-next) playerctl next 2>/dev/null ;;
    media-prev) playerctl previous 2>/dev/null ;;
    vol-up) hypr_global volume_up ;;
    vol-down) hypr_global volume_down ;;
    mute) hypr_global volume_mute ;;
    mic-mute) hypr_global mic_mute ;;
    bright-up) hypr_global brightness_up ;;
    bright-down) hypr_global brightness_down ;;
    workspace) hyprctl dispatch "hl.dsp.focus({ workspace = ${2:-1} })" >/dev/null 2>&1 ;;
    ambient) qs ipc call ambient toggle >/dev/null 2>&1 ;;
    screensaver) qs ipc call screensaver toggle >/dev/null 2>&1 ;;
    widgets) qs ipc call desktopwidgets toggleEdit >/dev/null 2>&1 ;;
    overview) qs ipc call windowoverview toggle >/dev/null 2>&1 ;;
    switcher) qs ipc call windowswitcher toggle >/dev/null 2>&1 ;;
    theme-dark) qs ipc call theme scheme dark >/dev/null 2>&1 ;;
    theme-light) qs ipc call theme scheme light >/dev/null 2>&1 ;;
    layout) qs ipc call layouts apply "${2:-island}" >/dev/null 2>&1 ;;
    settings) qs ipc call settings open "${2:-}" >/dev/null 2>&1 ;;
    lock) qs ipc call lock lock >/dev/null 2>&1 ;;
    power) qs ipc call power toggle >/dev/null 2>&1 ;;
    screenshot) hypr_global take_screenshot ;;
    reload) "${DOTS_DIR}/local/.local/bin/lyne" reload ;;
    daynight) if [[ "${2:-}" == on || "${2:-}" == off ]]; then qs ipc call wallpaper dayNightEnabled "${2:-off}" >/dev/null 2>&1; else echo "Usage: lyne remote daynight on|off" >&2; fi ;;
    -h|--help|help)
        echo "Usage: lyne remote [action]"
        echo ""
        echo "  menu                 Interactive remote control (default)"
        echo "  qr                   Show the SSH QR and command"
        echo "  gui                  Start the token-protected LAN control panel"
        echo "  gui-stop             Stop the control panel"
        echo "  gui-status           Show its URL and PID"
        echo "  desktop              Start the browser remote desktop (noVNC + wayvnc)"
        echo "  desktop-stop         Stop it"
        echo "  desktop-status       Show its URL and PIDs"
        echo "  status               Shell, theme, media, battery and connection"
        echo "  authorize KEY        Add a phone/PC public key to authorized_keys"
        echo "  launcher | dashboard [tab] | qs | notifications | dnd"
        echo "  media-play | media-next | media-prev"
        echo "  vol-up | vol-down | mute | mic-mute"
        echo "  bright-up | bright-down"
        echo "  workspace N | ambient | screensaver | widgets | overview | switcher"
        echo "  theme-dark | theme-light | layout ID | settings PAGE"
        echo "  lock | power | screenshot | reload"
        echo "  daynight on|off"
        ;;
    *) echo "lyne remote: unknown action '$1'"; echo "Run 'lyne remote --help'." >&2; exit 1 ;;
esac
