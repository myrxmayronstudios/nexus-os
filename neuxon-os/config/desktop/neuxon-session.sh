#!/usr/bin/env bash
# ============================================================================
# Neuxon OS v5.1 - Desktop Session Launcher
# Platform: Raspberry Pi 3B+ (ARM64 Cortex-A53, VideoCore IV vc4-kms-v3d)
# ============================================================================
set -euo pipefail

# Restore cursor and TTY cleanly on exit
trap 'tput cnorm 2>/dev/null || true' EXIT

# Silence TTY console bleed
clear
tput civis 2>/dev/null || true

# XDG Base Directories
export XDG_CONFIG_HOME="${HOME}/.config"
export XDG_DATA_HOME="${HOME}/.local/share"
export XDG_CACHE_HOME="${HOME}/.cache"
export XDG_STATE_HOME="${HOME}/.local/state"
export XDG_RUNTIME_DIR="/run/user/$(id -u)"

if [ ! -d "${XDG_RUNTIME_DIR}" ]; then
    mkdir -p "${XDG_RUNTIME_DIR}" 2>/dev/null || sudo mkdir -p "${XDG_RUNTIME_DIR}" 2>/dev/null || true
    sudo chown "$(id -u):$(id -g)" "${XDG_RUNTIME_DIR}" 2>/dev/null || true
    chmod 0700 "${XDG_RUNTIME_DIR}" 2>/dev/null || true
fi

# Wayland Session Environment
export XDG_SESSION_TYPE=wayland
export XDG_CURRENT_DESKTOP=labwc:wlroots
export XDG_SESSION_DESKTOP=labwc

# Toolkit Wayland Backends
export GDK_BACKEND=wayland,x11
export QT_QPA_PLATFORM="wayland;xcb"
export QT_WAYLAND_DISABLE_WINDOWDECORATION=1
export SDL_VIDEODRIVER=wayland
export MOZ_ENABLE_WAYLAND=1
export CLUTTER_BACKEND=wayland
export ELECTRON_OZONE_PLATFORM_HINT=wayland
export _JAVA_AWT_WM_NONREPARENTING=1
export TERM=foot

# VideoCore IV (BCM2837B0 / RPi 3B+) Workarounds
export WLR_NO_HARDWARE_CURSORS=1
export WLR_DRM_NO_MODIFIERS=1
export WLR_RENDERER=gles2

# GTK Theme & Cursor
export GTK_THEME=Adwaita-dark
export XCURSOR_THEME=Adwaita
export XCURSOR_SIZE=18

# Pre-flight config check and repair before starting labwc
if [ -x /usr/local/bin/neuxon-doctor ]; then
    /usr/local/bin/neuxon-doctor --boot-check || true
fi

# Start Compositor cleanly inside DBus session (no TTY bleed)
if command -v dbus-run-session >/dev/null 2>&1; then
    exec dbus-run-session -- labwc > /tmp/labwc.log 2>&1
else
    exec labwc > /tmp/labwc.log 2>&1
fi
