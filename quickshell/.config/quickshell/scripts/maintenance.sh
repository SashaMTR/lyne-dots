#!/usr/bin/env bash
# Maintenance helpers for Settings › System › Maintenance. The status is
# JSON so the QML side doesn't have to parse several commands.
set -u
export LC_ALL=C

status_dir="$HOME/linux-migration"
backup_dir="$status_dir/backups/auto"
aur_helper="${2:-yay}"

json_status() {
    local repo=0 aur=0
    local repo_out=""
    if command -v checkupdates >/dev/null 2>&1; then
        repo_out=$(timeout 45 checkupdates 2>/dev/null || true)
        repo=$(printf '%s\n' "$repo_out" | sed '/^$/d' | wc -l)
    fi
    local helper
    for helper in "$aur_helper" paru yay; do
        if command -v "$helper" >/dev/null 2>&1; then
            aur=$(timeout 45 "$helper" -Qua 2>/dev/null | sed '/^$/d' | wc -l)
            break
        fi
    done

    local backup="" backup_age=0 backup_size=0
    backup=$(ls -t "$backup_dir"/critical-*.tar.gz 2>/dev/null | head -1 || true)
    if [ -n "$backup" ] && [ -e "$backup" ]; then
        backup_age=$(( $(date +%s) - $(stat -c %Y "$backup") ))
        backup_size=$(stat -c %s "$backup")
    fi

    local smart="unknown" nvme_temp=0 nvme_spare=0 nvme_used=0 nvme_written="" nvme_critical=""
    if command -v smartctl >/dev/null 2>&1; then
        local smart_out smart_attrs
        smart_out=$(sudo -n smartctl -H /dev/nvme0n1 2>/dev/null || true)
        case "$smart_out" in
            *"PASSED"*) smart="PASSED" ;;
            *"FAILED"*) smart="FAILED" ;;
        esac
        smart_attrs=$(sudo -n smartctl -A /dev/nvme0n1 2>/dev/null || true)
        nvme_critical=$(printf '%s\n' "$smart_attrs" | awk -F: '/Critical Warning:/ {gsub(/^ +| +$/, "", $2); print $2; exit}')
        nvme_temp=$(printf '%s\n' "$smart_attrs" | awk -F: '/Temperature:/ {gsub(/[^0-9]/, "", $2); print $2; exit}')
        nvme_spare=$(printf '%s\n' "$smart_attrs" | awk -F: '/Available Spare:/ {gsub(/[^0-9]/, "", $2); print $2; exit}')
        nvme_used=$(printf '%s\n' "$smart_attrs" | awk -F: '/Percentage Used:/ {gsub(/[^0-9]/, "", $2); print $2; exit}')
        nvme_written=$(printf '%s\n' "$smart_attrs" | awk -F: '/Data Units Written:/ {sub(/^ +/, "", $2); print $2; exit}')
    fi

    local secure_boot="unknown" boot_entry=""
    if command -v bootctl >/dev/null 2>&1; then
        local boot_out
        boot_out=$(sudo -n bootctl status 2>/dev/null || true)
        secure_boot=$(printf '%s\n' "$boot_out" | awk -F': ' '/Secure Boot:/ {print $2; exit}')
        boot_entry=$(printf '%s\n' "$boot_out" | awk -F': ' '/Current Entry:/ {print $2; exit}')
    fi
    local pacnew=0
    pacnew=$(find /etc -name '*.pacnew' 2>/dev/null | wc -l)

    local failed_system failed_user
    failed_system=$(systemctl --failed --no-legend --no-pager 2>/dev/null | sed '/^$/d' | wc -l)
    failed_user=$(systemctl --user --failed --no-legend --no-pager 2>/dev/null | sed '/^$/d' | wc -l)

    local reboot=0
    if [ -e /run/reboot-required ] || [ -e /var/run/reboot-required ]; then
        reboot=1
    fi
    local running pkg
    running=$(uname -r)
    pkg=$(pacman -Q linux-cachyos 2>/dev/null | awk '{print $2}')
    if [ -n "$pkg" ] && [[ "$running" != "$pkg"* ]]; then
        reboot=1
    fi

    local disk_used disk_total disk_free
    read -r disk_used disk_total disk_free <<<"$(df -B1 / | awk 'NR==2 {print $3, $2, $4}')"

    local trash_size=0 trash_count=0 pkg_cache=0 thumb_size=0 journal_size=0
    if command -v du >/dev/null 2>&1; then
        trash_size=$(du -sb "$HOME/.local/share/Trash" 2>/dev/null | cut -f1)
        pkg_cache=$(du -sb /var/cache/pacman/pkg 2>/dev/null | cut -f1)
        thumb_size=$(du -sb "$HOME/.cache/thumbnails" 2>/dev/null | cut -f1)
        journal_size=$(du -sb /var/log/journal 2>/dev/null | cut -f1)
    fi
    if command -v gio >/dev/null 2>&1; then
        trash_count=$(gio trash --list 2>/dev/null | sed '/^$/d' | wc -l)
    fi

    jq -n \
        --argjson repo "$repo" \
        --argjson aur "$aur" \
        --arg backup "$backup" \
        --argjson backupAge "$backup_age" \
        --argjson backupSize "$backup_size" \
        --arg smart "$smart" \
        --argjson nvmeTemp "${nvme_temp:-0}" \
        --argjson nvmeSpare "${nvme_spare:-0}" \
        --argjson nvmeUsed "${nvme_used:-0}" \
        --arg nvmeWritten "$nvme_written" \
        --arg nvmeCritical "$nvme_critical" \
        --arg secureBoot "$secure_boot" \
        --arg bootEntry "$boot_entry" \
        --argjson pacnew "$pacnew" \
        --argjson failedSystem "$failed_system" \
        --argjson failedUser "$failed_user" \
        --argjson reboot "$reboot" \
        --argjson diskUsed "${disk_used:-0}" \
        --argjson diskTotal "${disk_total:-0}" \
        --argjson diskFree "${disk_free:-0}" \
        --argjson trashSize "${trash_size:-0}" \
        --argjson trashCount "${trash_count:-0}" \
        --argjson pkgCache "${pkg_cache:-0}" \
        --argjson thumbSize "${thumb_size:-0}" \
        --argjson journalSize "${journal_size:-0}" \
        --arg kernel "$running" \
        --argjson uptime "$(cut -d. -f1 /proc/uptime)" \
        '{repo: $repo, aur: $aur, backup: $backup, backupAge: $backupAge, backupSize: $backupSize, smart: $smart, nvmeTemp: $nvmeTemp, nvmeSpare: $nvmeSpare, nvmeUsed: $nvmeUsed, nvmeWritten: $nvmeWritten, nvmeCritical: $nvmeCritical, secureBoot: $secureBoot, bootEntry: $bootEntry, pacnew: $pacnew, failedSystem: $failedSystem, failedUser: $failedUser, reboot: $reboot, diskUsed: $diskUsed, diskTotal: $diskTotal, diskFree: $diskFree, trashSize: $trashSize, trashCount: $trashCount, pkgCache: $pkgCache, thumbSize: $thumbSize, journalSize: $journalSize, kernel: $kernel, uptime: $uptime}'
}

clean_pacman() {
    if command -v paccache >/dev/null 2>&1; then
        sudo -n paccache -rk1 >/dev/null 2>&1 || true
    fi
}

clean_journal() {
    sudo -n journalctl --vacuum-size=256M >/dev/null 2>&1 || true
}

case "${1:-}" in
    status)
        json_status
        ;;
    cleanup)
        clean_pacman
        clean_journal
        echo "ok"
        ;;
    clean-pacman)
        clean_pacman
        echo "ok"
        ;;
    clean-journal)
        clean_journal
        echo "ok"
        ;;
    clean-thumbs)
        rm -rf "$HOME/.cache/thumbnails"/* 2>/dev/null || true
        echo "ok"
        ;;
    empty-trash)
        if command -v gio >/dev/null 2>&1; then
            gio trash --empty >/dev/null 2>&1 || true
        fi
        echo "ok"
        ;;
    verify)
        latest=$(ls -t "$backup_dir"/critical-*.tar.gz 2>/dev/null | head -1 || true)
        if [ -z "$latest" ] || [ ! -f "$latest" ]; then
            echo "no backup found" >&2
            exit 1
        fi
        echo "archive=$(basename "$latest")"
        if [ -f "$latest.sha256" ]; then
            sha256sum -c "$latest.sha256" 2>&1 | tail -n 1
        else
            echo "sha256=missing"
        fi
        if tar -tzf "$latest" >/dev/null 2>&1; then
            echo "tar=ok entries=$(tar -tzf "$latest" 2>/dev/null | wc -l)"
        else
            echo "tar=FAILED"
            exit 1
        fi
        tmp=$(mktemp -d)
        if tar -xzf "$latest" -C "$tmp" --no-same-owner >/dev/null 2>&1; then
            echo "extract=ok"
        else
            echo "extract=FAILED"
            rm -rf "$tmp"
            exit 1
        fi
        rm -rf "$tmp"
        ;;
    backup)
        if [ -x /usr/local/bin/backup-critical-configs.sh ]; then
            sudo -n /usr/local/bin/backup-critical-configs.sh 2>&1 | tail -n 2
        elif [ -x "$status_dir/backup-critical-configs.sh" ]; then
            bash "$status_dir/backup-critical-configs.sh" 2>&1 | tail -n 2
        else
            echo "backup script not found" >&2
            exit 1
        fi
        ;;
    *)
        echo "usage: maintenance.sh status [aur-helper] | cleanup | empty-trash | backup" >&2
        exit 2
        ;;
esac
