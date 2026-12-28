#!/usr/bin/env bash
# ============================================================================
# Neuxon OS v5.4 — Master In-Place Flagship Deployment & Patch Engine
# Platform: Raspberry Pi 3B+ (ARM64, Cortex-A53, VideoCore IV vc4-kms-v3d)
# Usage: sudo bash apply-neuxon-v5.sh
# ============================================================================
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

echo -e "${BOLD}${CYAN}╔════════════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}${CYAN}║     NEUXON OS v5.4 — MASTER FLAGSHIP DEPLOYMENT & PATCH ENGINE         ║${NC}"
echo -e "${BOLD}${CYAN}╚════════════════════════════════════════════════════════════════════════╝${NC}"

if [ "$(id -u)" -ne 0 ]; then
    echo -e "${RED}[ERROR] Run this script as root (sudo bash apply-neuxon-v5.sh).${NC}"
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${SCRIPT_DIR}/neuxon-os/config/desktop"
SYS_DIR="${SCRIPT_DIR}/neuxon-os/config/system"

if [ ! -d "${CONFIG_DIR}" ]; then
    echo -e "${RED}[ERROR] Missing config source directory: ${CONFIG_DIR}${NC}"
    exit 1
fi

TARGET_USER="${SUDO_USER:-neuxon}"
TARGET_HOME="$(getent passwd "${TARGET_USER}" | cut -d: -f6 || true)"
[ -z "${TARGET_HOME}" ] && TARGET_HOME="/home/${TARGET_USER}"

echo -e "${BLUE}[ 1/7 ] Auditing & Installing System Dependencies...${NC}"
if command -v apt-get >/dev/null 2>&1; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y
    apt-get install -y --no-install-recommends \
        labwc wlr-randr waybar foot fuzzel btop mako-notifier \
        swaybg swaylock swayidle grim slurp wl-clipboard wtype \
        pcmanfm mousepad imv zathura zathura-pdf-poppler \
        gvfs gvfs-backends gvfs-fuse udisks2 libfm-modules lxmenu-data \
        xdg-user-dirs xdg-desktop-portal xdg-desktop-portal-wlr xdg-desktop-portal-gtk \
        lxpolkit pipewire pipewire-pulse pipewire-alsa libspa-0.2-modules wireplumber \
        alsa-utils pavucontrol systemd-timesyncd wireless-regdb iw \
        exfatprogs ntfs-3g zip unzip p7zip-full parted cloud-guest-utils \
        python3-gi gir1.2-gtk-3.0 libwebkit2gtk-4.1-0 gir1.2-webkit2-4.1 glib-networking \
        gstreamer1.0-plugins-base gstreamer1.0-plugins-good gstreamer1.0-plugins-bad gstreamer1.0-libav \
        python3-pil libglib2.0-bin \
        fonts-jetbrains-mono fonts-noto-color-emoji papirus-icon-theme || true
    apt-get install -y --no-install-recommends raspi-utils 2>/dev/null || true
    systemctl unmask systemd-timesyncd.service 2>/dev/null || true
    systemctl enable --now systemd-timesyncd.service 2>/dev/null || true
elif command -v apk >/dev/null 2>&1; then
    apk update
    apk add --no-cache \
        labwc waybar foot fuzzel btop mako swaybg swaylock swayidle \
        grim slurp wl-clipboard wtype pcmanfm py3-gobject3 \
        gtk+3.0 webkit2gtk-4.1 py3-pillow font-jetbrains-mono
fi

echo -e "${BLUE}[ 2/7 ] Backing up Existing User Configuration...${NC}"
if [ -d "${TARGET_HOME}/.config" ]; then
    BACKUP_DIR="${TARGET_HOME}/.config.bak-$(date +%Y%m%d-%H%M%S)"
    cp -r "${TARGET_HOME}/.config" "${BACKUP_DIR}"
    echo -e "       ${GREEN}Backup archived to: ${BACKUP_DIR}${NC}"
fi

echo -e "${BLUE}[ 3/7 ] Deploying Obsidian Configs, Theme, Portals & MIME Defaults...${NC}"
for target_base in "${TARGET_HOME}/.config" "/etc/skel/.config" "/etc/xdg"; do
    mkdir -p "${target_base}"
    for mod in labwc waybar fuzzel foot gtk-3.0 gtk-4.0 mako btop swaylock bottom micro xdg-desktop-portal; do
        if [ -d "${CONFIG_DIR}/${mod}" ]; then
            mkdir -p "${target_base}/${mod}"
            cp -r "${CONFIG_DIR}/${mod}"/* "${target_base}/${mod}/"
        fi
    done
    [ -f "${CONFIG_DIR}/mimeapps.list" ] && cp "${CONFIG_DIR}/mimeapps.list" "${target_base}/mimeapps.list"
done

mkdir -p /usr/share/themes/Neuxon-Obsidian/openbox-3
[ -f "${CONFIG_DIR}/labwc/themerc" ] && cp "${CONFIG_DIR}/labwc/themerc" /usr/share/themes/Neuxon-Obsidian/openbox-3/themerc

mkdir -p /etc/neuxon/defaults/labwc /etc/neuxon/defaults/waybar
cp -r "${CONFIG_DIR}/labwc"/* /etc/neuxon/defaults/labwc/ 2>/dev/null || true
cp -r "${CONFIG_DIR}/waybar"/* /etc/neuxon/defaults/waybar/ 2>/dev/null || true

# System tuning updates
if [ -d "${SYS_DIR}" ]; then
    [ -f "${SYS_DIR}/sysctl-neuxon.conf" ] && cp "${SYS_DIR}/sysctl-neuxon.conf" /etc/sysctl.d/99-neuxon.conf
    [ -f "${SYS_DIR}/tmpfiles-neuxon.conf" ] && cp "${SYS_DIR}/tmpfiles-neuxon.conf" /etc/tmpfiles.d/neuxon.conf
    if [ -f "${SYS_DIR}/timesyncd-neuxon.conf" ]; then
        mkdir -p /etc/systemd/timesyncd.conf.d
        cp "${SYS_DIR}/timesyncd-neuxon.conf" /etc/systemd/timesyncd.conf.d/neuxon.conf
    fi
    if [ -f "${SYS_DIR}/zram-setup.sh" ]; then
        cp "${SYS_DIR}/zram-setup.sh" /usr/local/sbin/zram-setup.sh
        chmod 755 /usr/local/sbin/zram-setup.sh
    fi
    [ -f "${SYS_DIR}/neuxon-performance.service" ] && cp "${SYS_DIR}/neuxon-performance.service" /etc/systemd/system/neuxon-performance.service
fi

mkdir -p "${TARGET_HOME}/.local/share/neuxon" "${TARGET_HOME}/Pictures/Screenshots"
mkdir -p /usr/local/share/neuxon /usr/share/backgrounds /usr/share/applications
[ -f "${CONFIG_DIR}/startpage.html" ] && cp "${CONFIG_DIR}/startpage.html" /usr/local/share/neuxon/startpage.html
[ -f "${CONFIG_DIR}/startpage.html" ] && cp "${CONFIG_DIR}/startpage.html" "${TARGET_HOME}/.local/share/neuxon/startpage.html"

for df in "${CONFIG_DIR}"/*.desktop "${CONFIG_DIR}/applications"/*.desktop; do
    [ -f "${df}" ] && cp "${df}" /usr/share/applications/
done
update-desktop-database /usr/share/applications 2>/dev/null || true

echo -e "${BLUE}[ 4/7 ] Installing Scripts & Safe btop Wrapper...${NC}"
SCRIPTS=(
    neuxon-doctor neuxon-launch neuxon-menu neuxon-session.sh
    neuxon-web neuxon-browser neuxon-files neuxon-notes neuxon-settings
    neuxon-lock neuxon-idle neuxon-screenshot neuxon-ws neuxon-layout
    neuxon-btop-open neuxon-btop-widget neuxon-btop-gadget
    neuxon-gen-wallpaper neuxon-sysinfo-widget neuxon-telemetry-widget
    neuxon-net-widget neuxon-notes-widget neuxon-matrix-widget
    neuxon-control neuxon-hud neuxon-calc neuxon-power
    neuxon-volume-status neuxon-zram-status
)
for scr in "${SCRIPTS[@]}"; do
    if [ -f "${CONFIG_DIR}/${scr}" ]; then
        cp "${CONFIG_DIR}/${scr}" "/usr/local/bin/${scr}"
        chmod 755 "/usr/local/bin/${scr}"
    fi
done

if [ -f /usr/bin/btop ] && [ ! -L /usr/bin/btop ] && [ ! -f /usr/bin/btop.real ]; then
    if command -v dpkg-divert >/dev/null 2>&1; then
        dpkg-divert --local --rename --divert /usr/bin/btop.real --add /usr/bin/btop 2>/dev/null || mv /usr/bin/btop /usr/bin/btop.real
    else
        mv /usr/bin/btop /usr/bin/btop.real
    fi
    chmod 755 /usr/bin/btop.real
fi
if [ -f /usr/local/bin/btop ] && [ ! -L /usr/local/bin/btop ] && [ ! -f /usr/local/bin/btop.real ]; then
    if ! head -c 2 /usr/local/bin/btop 2>/dev/null | grep -q '^#!'; then
        mv /usr/local/bin/btop /usr/local/bin/btop.real
        chmod 755 /usr/local/bin/btop.real
    fi
fi
if [ ! -f /usr/bin/btop.real ] && [ -f /usr/local/bin/btop.real ]; then
    cp -a /usr/local/bin/btop.real /usr/bin/btop.real
elif [ -f /usr/bin/btop.real ] && [ ! -f /usr/local/bin/btop.real ]; then
    cp -a /usr/bin/btop.real /usr/local/bin/btop.real
fi
if [ -f "${CONFIG_DIR}/btop-wrapper" ]; then
    cp "${CONFIG_DIR}/btop-wrapper" /usr/local/bin/btop
    chmod 755 /usr/local/bin/btop
    ln -sf /usr/local/bin/btop /usr/bin/btop
fi

echo -e "${BLUE}[ 5/7 ] Wallpaper & Font Cache...${NC}"
WP_SRC="${SCRIPT_DIR}/neuxon-os/config/branding/wallpapers"
mkdir -p /usr/share/backgrounds /usr/share/backgrounds/neuxon
if [ -d "${WP_SRC}" ]; then
    cp -f "${WP_SRC}"/* /usr/share/backgrounds/neuxon/ 2>/dev/null || true
    for wp in neuxon-botanical.png default.png neuxon-binary.png; do
        [ -f "${WP_SRC}/${wp}" ] && cp -f "${WP_SRC}/${wp}" "/usr/share/backgrounds/${wp}"
    done
    chmod 644 /usr/share/backgrounds/neuxon/* /usr/share/backgrounds/*.png 2>/dev/null || true
fi
if [ ! -f /usr/share/backgrounds/neuxon-botanical.png ] && [ -x /usr/local/bin/neuxon-gen-wallpaper ]; then
    /usr/local/bin/neuxon-gen-wallpaper >/dev/null 2>&1 || true
fi
fc-cache -fv >/dev/null 2>&1 || true

echo -e "${BLUE}[ 6/7 ] Permissions & Self-Audit...${NC}"
chown -R "${TARGET_USER}:${TARGET_USER}" "${TARGET_HOME}/.config" "${TARGET_HOME}/.local" "${TARGET_HOME}/Pictures" 2>/dev/null || true

RC_OK=1; MENU_OK=1; TOP_OK=1; DOCK_OK=1; PY_OK=1
python3 -c "import xml.etree.ElementTree as ET; ET.parse('${TARGET_HOME}/.config/labwc/rc.xml')" >/dev/null 2>&1 || RC_OK=0
python3 -c "import xml.etree.ElementTree as ET; ET.parse('${TARGET_HOME}/.config/labwc/menu.xml')" >/dev/null 2>&1 || MENU_OK=0
python3 -c "import json; json.load(open('${TARGET_HOME}/.config/waybar/config-top.jsonc'))" >/dev/null 2>&1 || TOP_OK=0
python3 -c "import json; json.load(open('${TARGET_HOME}/.config/waybar/config-dock.jsonc'))" >/dev/null 2>&1 || DOCK_OK=0
for p in /usr/local/bin/neuxon-web /usr/local/bin/neuxon-calc /usr/local/bin/neuxon-notes /usr/local/bin/neuxon-settings /usr/local/bin/neuxon-power /usr/local/bin/neuxon-layout /usr/local/bin/neuxon-gen-wallpaper; do
    [ -f "$p" ] && (python3 -m py_compile "$p" >/dev/null 2>&1 || PY_OK=0)
done

echo -e "${BLUE}[ 7/7 ] Reloading Active Session (if running)...${NC}"
if pgrep -x labwc >/dev/null 2>&1; then
    su - "${TARGET_USER}" -c "labwc --reconfigure" 2>/dev/null || true
fi
if pgrep -x waybar >/dev/null 2>&1; then
    pkill -x waybar 2>/dev/null || true
    sleep 0.4
    su - "${TARGET_USER}" -c "waybar -c ~/.config/waybar/config-top.jsonc -s ~/.config/waybar/style.css >/tmp/waybar-top.log 2>&1 &" 2>/dev/null || true
    su - "${TARGET_USER}" -c "waybar -c ~/.config/waybar/config-dock.jsonc -s ~/.config/waybar/style.css >/tmp/waybar-dock.log 2>&1 &" 2>/dev/null || true
fi

echo ""
echo -e "${BOLD}${GREEN}========================================================================${NC}"
echo -e "${BOLD}${GREEN}             NEUXON OS v5.4 DEPLOYMENT VERIFICATION SUMMARY             ${NC}"
echo -e "${BOLD}${GREEN}========================================================================${NC}"
[ $RC_OK -eq 1 ] && echo -e "  ${GREEN}[ PASS ]${NC} Labwc rc.xml" || echo -e "  ${RED}[ FAIL ]${NC} Labwc rc.xml"
[ $MENU_OK -eq 1 ] && echo -e "  ${GREEN}[ PASS ]${NC} Labwc menu.xml" || echo -e "  ${RED}[ FAIL ]${NC} Labwc menu.xml"
[ $TOP_OK -eq 1 ] && echo -e "  ${GREEN}[ PASS ]${NC} Waybar config-top.jsonc" || echo -e "  ${RED}[ FAIL ]${NC} Waybar config-top.jsonc"
[ $DOCK_OK -eq 1 ] && echo -e "  ${GREEN}[ PASS ]${NC} Waybar config-dock.jsonc" || echo -e "  ${RED}[ FAIL ]${NC} Waybar config-dock.jsonc"
[ $PY_OK -eq 1 ] && echo -e "  ${GREEN}[ PASS ]${NC} Python Apps & Layout Engine" || echo -e "  ${RED}[ FAIL ]${NC} Python syntax failure"
echo -e "${BOLD}${GREEN}========================================================================${NC}"
exit $(( (RC_OK & MENU_OK & TOP_OK & DOCK_OK & PY_OK) ? 0 : 1 ))
