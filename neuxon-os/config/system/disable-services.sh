#!/usr/bin/env bash
set -euo pipefail

# ============================================================================
# Neuxon OS v5.1 - Service Optimizer
# Reduces memory footprint and speeds up boot while KEEPING NTP time sync
# (essential on Raspberry Pi 3B+, which has no hardware RTC, for HTTPS/TLS!).
# ============================================================================

echo "=== Neuxon OS Service Optimizer ==="

DISABLE_SERVICES=(
    bluetooth.service
    hciuart.service
    ModemManager.service
    avahi-daemon.service
    avahi-daemon.socket
    triggerhappy.service
    triggerhappy.socket
    cups.service
    cups-browsed.service
    apt-daily.service
    apt-daily.timer
    apt-daily-upgrade.service
    apt-daily-upgrade.timer
    man-db.timer
    e2scrub_all.timer
    e2scrub_reap.service
    motd-news.timer
    phpsessionclean.timer
    remote-fs.target
)

MASK_SERVICES=(
    ModemManager.service
    avahi-daemon.service
    cups.service
    cups-browsed.service
    triggerhappy.service
)

for svc in "${DISABLE_SERVICES[@]}"; do
    if systemctl list-unit-files "${svc}" &>/dev/null; then
        echo "[DISABLE] ${svc}"
        systemctl disable "${svc}" 2>/dev/null || true
    fi
done

for svc in "${MASK_SERVICES[@]}"; do
    echo "[MASK] ${svc}"
    systemctl mask "${svc}" 2>/dev/null || true
done

# Ensure NTP time sync IS enabled (Pi 3B+ has no RTC; HTTPS breaks without it)
systemctl unmask systemd-timesyncd.service 2>/dev/null || true
systemctl enable systemd-timesyncd.service 2>/dev/null || true

# Configure journald for low-RAM volatile logging (keep notice/warning/err)
mkdir -p /etc/systemd/journald.conf.d
cat > /etc/systemd/journald.conf.d/neuxon.conf << 'JOURNALEOF'
[Journal]
Storage=volatile
SystemMaxUse=16M
RuntimeMaxUse=16M
MaxLevelStore=notice
MaxLevelSyslog=warning
MaxLevelKMsg=notice
MaxLevelConsole=err
Compress=yes
JOURNALEOF

echo "[DONE] Services optimized for Neuxon OS"
