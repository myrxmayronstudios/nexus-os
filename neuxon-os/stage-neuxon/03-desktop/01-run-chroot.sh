#!/usr/bin/env bash
###############################################################################
# STAGE 03: Desktop Environment Installation
# Runs INSIDE chroot (rootfs is /)
###############################################################################
set -euo pipefail

echo "[STAGE-03] ============================================"
echo "[STAGE-03] Installing desktop environment & Wayland components"
echo "[STAGE-03] ============================================"

export DEBIAN_FRONTEND=noninteractive

# --------------------------------------------------------------------------
# 1. Update package lists
# --------------------------------------------------------------------------
echo "[STAGE-03] Running apt-get update ..."
apt-get update -y

# --------------------------------------------------------------------------
# 2. Install Wayland and Labwc
# --------------------------------------------------------------------------
echo "[STAGE-03] Installing Labwc and Wayland components ..."
apt-get install -y --no-install-recommends \
    labwc \
    wlr-randr \
    seatd \
    xwayland \
    swaybg \
    swaylock \
    swayidle

echo "[STAGE-03] Labwc and Wayland installed"

# --------------------------------------------------------------------------
# 3. Install Waybar & Audio Subsystem
# --------------------------------------------------------------------------
echo "[STAGE-03] Installing Waybar & Audio Subsystem ..."
apt-get install -y --no-install-recommends \
    waybar \
    fonts-font-awesome \
    pipewire \
    pipewire-pulse \
    pipewire-alsa \
    libspa-0.2-modules \
    wireplumber \
    alsa-utils \
    pavucontrol

echo "[STAGE-03] Waybar and audio installed"

# --------------------------------------------------------------------------
# 4. Install Fuzzel & Foot terminal
# --------------------------------------------------------------------------
echo "[STAGE-03] Installing Fuzzel and Foot terminal ..."
apt-get install -y --no-install-recommends \
    fuzzel \
    foot

echo "[STAGE-03] Fuzzel and Foot installed"

# --------------------------------------------------------------------------
# 5. Install supporting utilities, polkit, and image tools
# --------------------------------------------------------------------------
echo "[STAGE-03] Installing supporting packages ..."
apt-get install -y --no-install-recommends \
    grim \
    slurp \
    wl-clipboard \
    libnotify-bin \
    mako-notifier \
    polkitd \
    pkexec \
    lxpolkit \
    xdg-desktop-portal \
    xdg-desktop-portal-wlr \
    xdg-desktop-portal-gtk \
    xdg-user-dirs \
    gvfs \
    gvfs-backends \
    gvfs-fuse \
    udisks2 \
    libfm-modules \
    lxmenu-data \
    libglib2.0-bin \
    dbus-x11 \
    xdg-utils \
    desktop-file-utils \
    shared-mime-info \
    librsvg2-bin \
    imagemagick \
    mpv

echo "[STAGE-03] Supporting packages installed"

# --------------------------------------------------------------------------
# 6. Install fonts & themes
# --------------------------------------------------------------------------
echo "[STAGE-03] Installing fonts & theme icons ..."
apt-get install -y --no-install-recommends \
    fonts-jetbrains-mono \
    fonts-dejavu-core \
    fonts-hack \
    fonts-noto-core \
    fonts-noto-color-emoji \
    papirus-icon-theme \
    adwaita-icon-theme \
    libgtk-3-0 \
    python3-gi \
    gir1.2-gtk-3.0 \
    libwebkit2gtk-4.1-0 \
    gir1.2-webkit2-4.1 \
    glib-networking \
    gstreamer1.0-plugins-base \
    gstreamer1.0-plugins-good \
    gstreamer1.0-plugins-bad \
    gstreamer1.0-libav \
    python3-pil \
    gtk-update-icon-cache || {
        echo "[STAGE-03] Retrying dpkg --configure -a (QEMU py3compile BrokenPipe recovery)..."
        dpkg --configure -a || dpkg --configure -a
        apt-get install -f -y --no-install-recommends
    }

fc-cache -fv || true

echo "[STAGE-03] Fonts and themes installed"

# --------------------------------------------------------------------------
# 7. Install Mesa / GPU drivers for VideoCore IV
# --------------------------------------------------------------------------
echo "[STAGE-03] Installing Mesa/GPU drivers for VideoCore IV ..."
apt-get install -y --no-install-recommends \
    mesa-utils \
    libgl1-mesa-dri

echo "[STAGE-03] Mesa/GPU drivers installed"

# --------------------------------------------------------------------------
# 7b. Install Chromium Browser, Viewers & Optimized GUI / CLI Utilities
# --------------------------------------------------------------------------
echo "[STAGE-03] Installing Chromium browser, GUI file manager, image/PDF viewers & apps..."
apt-get install -y --no-install-recommends \
    chromium \
    pcmanfm \
    mousepad \
    imv \
    zathura \
    zathura-pdf-poppler \
    galculator \
    cmus \
    mc \
    ncdu \
    tree \
    bc \
    w3m \
    btop \
    wtype 2>/dev/null || \
apt-get install -y --no-install-recommends \
    pcmanfm \
    mousepad \
    imv \
    zathura \
    zathura-pdf-poppler \
    galculator \
    cmus \
    mc \
    ncdu \
    tree \
    bc \
    w3m \
    btop \
    wtype 2>/dev/null || true

echo "[STAGE-03] Browser and GUI/CLI utilities provisioned" 

# --------------------------------------------------------------------------
# 8. Set up neuxon user
# --------------------------------------------------------------------------
echo "[STAGE-03] Setting up neuxon user ..."

if ! id -u neuxon &>/dev/null; then
    useradd -m -s /bin/bash -G sudo,adm,video,audio,input,render,netdev,plugdev,dialout neuxon
    echo "[STAGE-03] Created user 'neuxon'"
else
    echo "[STAGE-03] User 'neuxon' already exists, ensuring group membership ..."
    usermod -aG sudo,adm,video,audio,input,render,netdev,plugdev,dialout neuxon
fi

echo "neuxon:neuxon" | chpasswd
echo "[STAGE-03] Password set for neuxon"

# Single clean sudoers file for neuxon (avoids duplicate rules)
rm -f /etc/sudoers.d/neuxon
echo "neuxon ALL=(ALL:ALL) NOPASSWD: ALL" > /etc/sudoers.d/010-neuxon
chmod 440 /etc/sudoers.d/010-neuxon

mkdir -p /home/neuxon/.config /etc/skel/.config
echo "[STAGE-03] User setup complete"

# --------------------------------------------------------------------------
# 9. Copy desktop configuration files (to /home/neuxon, /etc/skel, /etc/xdg)
# --------------------------------------------------------------------------
echo "[STAGE-03] Copying desktop configuration files ..."

CONFIG_SRC="/tmp/neuxon-config/desktop"

for target_dir in /home/neuxon/.config /etc/skel/.config /etc/xdg; do
    mkdir -p "${target_dir}"

    for mod in labwc waybar fuzzel foot gtk-3.0 gtk-4.0 mako btop swaylock starship zellij helix bottom micro xdg-desktop-portal; do
        if [ -d "${CONFIG_SRC}/${mod}" ]; then
            mkdir -p "${target_dir}/${mod}"
            cp -r "${CONFIG_SRC}/${mod}"/* "${target_dir}/${mod}/"
        fi
    done

    if [ -f "${CONFIG_SRC}/mimeapps.list" ]; then
        cp "${CONFIG_SRC}/mimeapps.list" "${target_dir}/mimeapps.list"
    fi
done

# Install named Labwc theme so <name>Neuxon-Obsidian</name> resolves cleanly
mkdir -p /usr/share/themes/Neuxon-Obsidian/openbox-3
if [ -f "${CONFIG_SRC}/labwc/themerc" ]; then
    cp "${CONFIG_SRC}/labwc/themerc" /usr/share/themes/Neuxon-Obsidian/openbox-3/themerc
fi

# Golden default templates for Neuxon Doctor recovery
mkdir -p /etc/neuxon/defaults/labwc /etc/neuxon/defaults/waybar
if [ -d "${CONFIG_SRC}/labwc" ]; then
    cp -r "${CONFIG_SRC}/labwc"/* /etc/neuxon/defaults/labwc/
fi
if [ -d "${CONFIG_SRC}/waybar" ]; then
    cp -r "${CONFIG_SRC}/waybar"/* /etc/neuxon/defaults/waybar/
fi

# Install local share directory & startpage.html
mkdir -p /usr/local/share/neuxon /home/neuxon/.local/share/neuxon /etc/skel/.local/share/neuxon
if [ -f "${CONFIG_SRC}/startpage.html" ]; then
    cp "${CONFIG_SRC}/startpage.html" /usr/local/share/neuxon/startpage.html
    cp "${CONFIG_SRC}/startpage.html" /home/neuxon/.local/share/neuxon/startpage.html
    cp "${CONFIG_SRC}/startpage.html" /etc/skel/.local/share/neuxon/startpage.html
fi

# Install MPV system configuration
mkdir -p /etc/mpv
if [ -f /tmp/neuxon-config/system/mpv/mpv.conf ]; then
    cp /tmp/neuxon-config/system/mpv/mpv.conf /etc/mpv/mpv.conf
    echo "[STAGE-03] Installed /etc/mpv/mpv.conf"
fi

# --------------------------------------------------------------------------
# 10. Install Custom Preloaded Utilities, Self-Healing Daemon & Desktop Widgets
# --------------------------------------------------------------------------
echo "[STAGE-03] Installing Neuxon utilities, self-healing supervisor & widgets..."

for util in neuxon-doctor \
            neuxon-launch \
            neuxon-menu \
            neuxon-web \
            neuxon-browser \
            neuxon-files \
            neuxon-notes \
            neuxon-settings \
            neuxon-lock \
            neuxon-idle \
            neuxon-screenshot \
            neuxon-ws \
            neuxon-layout \
            neuxon-btop-open \
            neuxon-btop-widget \
            neuxon-btop-gadget \
            neuxon-gen-wallpaper \
            neuxon-sysinfo-widget \
            neuxon-telemetry-widget \
            neuxon-net-widget \
            neuxon-notes-widget \
            neuxon-matrix-widget \
            neuxon-control \
            neuxon-hud \
            neuxon-calc \
            neuxon-power \
            neuxon-zram-status \
            neuxon-volume-status; do
    if [ -f "${CONFIG_SRC}/${util}" ]; then
        cp "${CONFIG_SRC}/${util}" "/usr/local/bin/${util}"
        chmod 755 "/usr/local/bin/${util}"
        echo "[STAGE-03] Installed /usr/local/bin/${util}"
    fi
done

# Install btop wrapper safely with dpkg-divert so apt upgrades never overwrite it
if [ -f /usr/bin/btop ] && [ ! -L /usr/bin/btop ] && [ ! -f /usr/bin/btop.real ]; then
    dpkg-divert --local --rename --divert /usr/bin/btop.real --add /usr/bin/btop 2>/dev/null || mv /usr/bin/btop /usr/bin/btop.real
    chmod 755 /usr/bin/btop.real
fi
if [ -f /usr/local/bin/btop ] && [ ! -L /usr/local/bin/btop ] && [ ! -f /usr/local/bin/btop.real ]; then
    if ! head -c 2 /usr/local/bin/btop 2>/dev/null | grep -q '^#!'; then
        mv /usr/local/bin/btop /usr/local/bin/btop.real
        chmod 755 /usr/local/bin/btop.real
    fi
fi

# Cross-populate real btop binary cleanly (fixes copy-paste bug!)
if [ ! -f /usr/bin/btop.real ] && [ -f /usr/local/bin/btop.real ]; then
    cp -a /usr/local/bin/btop.real /usr/bin/btop.real
elif [ -f /usr/bin/btop.real ] && [ ! -f /usr/local/bin/btop.real ]; then
    cp -a /usr/bin/btop.real /usr/local/bin/btop.real
fi

if [ -f "${CONFIG_SRC}/btop-wrapper" ]; then
    cp "${CONFIG_SRC}/btop-wrapper" /usr/local/bin/btop
    chmod 755 /usr/local/bin/btop
    ln -sf /usr/local/bin/btop /usr/bin/btop
    echo "[STAGE-03] Installed /usr/local/bin/btop and symlinked /usr/bin/btop guard wrapper"
fi

# Install wallpaper assets if present, or generate default botanical wallpaper
mkdir -p /usr/share/backgrounds /usr/share/backgrounds/neuxon
for wp_name in neuxon-botanical.png default.png neuxon-binary.png; do
    if [ -f "/tmp/neuxon-config/branding/wallpapers/${wp_name}" ]; then
        cp "/tmp/neuxon-config/branding/wallpapers/${wp_name}" "/usr/share/backgrounds/${wp_name}"
        cp "/tmp/neuxon-config/branding/wallpapers/${wp_name}" "/usr/share/backgrounds/neuxon/${wp_name}"
        chmod 644 "/usr/share/backgrounds/${wp_name}" "/usr/share/backgrounds/neuxon/${wp_name}"
        echo "[STAGE-03] Installed wallpaper ${wp_name}"
    fi
done
if [ ! -f /usr/share/backgrounds/neuxon-botanical.png ] && [ -x /usr/local/bin/neuxon-gen-wallpaper ]; then
    /usr/local/bin/neuxon-gen-wallpaper >/dev/null 2>&1 || true
    echo "[STAGE-03] Generated fallback default wallpaper"
fi

# Install all .desktop application launchers into /usr/share/applications/
mkdir -p /usr/share/applications
for df in "${CONFIG_SRC}"/*.desktop "${CONFIG_SRC}/applications"/*.desktop; do
    if [ -f "${df}" ]; then
        cp "${df}" /usr/share/applications/
        echo "[STAGE-03] Installed $(basename "${df}")"
    fi
done

# --------------------------------------------------------------------------
# 11. Install neuxon-session.sh
# --------------------------------------------------------------------------
echo "[STAGE-03] Installing neuxon-session.sh ..."

if [ -f "${CONFIG_SRC}/neuxon-session.sh" ]; then
    cp "${CONFIG_SRC}/neuxon-session.sh" /usr/local/bin/neuxon-session.sh
else
    cat > /usr/local/bin/neuxon-session.sh << 'SESSIONEOF'
#!/usr/bin/env bash
clear
tput civis 2>/dev/null || true

export XDG_RUNTIME_DIR="/run/user/$(id -u)"
mkdir -p "${XDG_RUNTIME_DIR}" 2>/dev/null || sudo mkdir -p "${XDG_RUNTIME_DIR}"
chmod 0700 "${XDG_RUNTIME_DIR}" 2>/dev/null || true

export XDG_SESSION_TYPE=wayland
export XDG_CURRENT_DESKTOP=labwc:wlroots
export XDG_SESSION_DESKTOP=labwc
export WLR_NO_HARDWARE_CURSORS=1
export WLR_DRM_NO_ATOMIC=1
export WLR_RENDERER=gles2
export TERM=foot

if [ -x /usr/local/bin/neuxon-doctor ]; then
    /usr/local/bin/neuxon-doctor --boot-check || true
fi

if command -v dbus-run-session &>/dev/null; then
    exec dbus-run-session -- labwc > /tmp/labwc.log 2>&1
else
    exec labwc > /tmp/labwc.log 2>&1
fi
SESSIONEOF
fi

chmod 755 /usr/local/bin/neuxon-session.sh
echo "[STAGE-03] neuxon-session.sh installed"

# --------------------------------------------------------------------------
# 12. Configure auto-start on tty1 (.bash_profile)
# --------------------------------------------------------------------------
echo "[STAGE-03] Configuring auto-start on tty1 ..."

cat > /home/neuxon/.bash_profile << 'EOF'
# ~/.bash_profile - Neuxon OS
if [ -f "${HOME}/.bashrc" ]; then
    . "${HOME}/.bashrc"
fi

# Auto-start Wayland session on tty1
if [ -z "${WAYLAND_DISPLAY:-}" ] && [ "$(tty 2>/dev/null || true)" = "/dev/tty1" ]; then
    exec /usr/local/bin/neuxon-session.sh
fi
EOF

cp /home/neuxon/.bash_profile /etc/skel/.bash_profile

# --------------------------------------------------------------------------
# 13. Configure .bashrc (Starship, Fastfetch, Zoxide, Aliases)
# --------------------------------------------------------------------------
echo "[STAGE-03] Configuring .bashrc with Starship & Fastfetch..."

cat > /home/neuxon/.bashrc << 'BASHRCEOF'
# ~/.bashrc - Neuxon OS
case $- in
    *i*) ;;
      *) return;;
esac

HISTCONTROL=ignoreboth
HISTSIZE=2000
HISTFILESIZE=4000
shopt -s histappend checkwinsize

# Colored commands
alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

# Modern CLI alternatives
if command -v eza &>/dev/null; then
    alias ls='eza --icons=never'
    alias ll='eza -lh --icons=never'
    alias la='eza -a --icons=never'
fi

if command -v bat &>/dev/null; then
    alias cat='bat --paging=never'
fi

if command -v fd &>/dev/null; then
    alias find='fd'
fi

if command -v rg &>/dev/null; then
    alias grep='rg'
fi

if command -v micro &>/dev/null; then
    export EDITOR=micro
    export VISUAL=micro
elif command -v hx &>/dev/null; then
    export EDITOR=hx
    export VISUAL=hx
fi

# Initialize Zoxide
if command -v zoxide &>/dev/null; then
    eval "$(zoxide init bash)"
fi

# Initialize Starship Prompt or Fallback
if command -v starship &>/dev/null; then
    eval "$(starship init bash)"
else
    PS1='\[\033[1;37m\]◆ \[\033[38;5;245m\]\u@neuxon \[\033[1;37m\]\w \[\033[0m\]\$ '
fi

# Fastfetch banner on interactive non-tty1 terminal (never inside desktop widgets!)
if [ -z "${NEUXON_WIDGET:-}" ] && command -v fastfetch &>/dev/null && tty -s 2>/dev/null; then
    if [ "$(tty 2>/dev/null || true)" != "/dev/tty1" ]; then
        fastfetch
    fi
fi
BASHRCEOF

cp /home/neuxon/.bashrc /etc/skel/.bashrc

# --------------------------------------------------------------------------
# 14. Autologin on tty1
# --------------------------------------------------------------------------
echo "[STAGE-03] Configuring autologin on tty1 ..."
mkdir -p /etc/systemd/system/getty@tty1.service.d

cat > /etc/systemd/system/getty@tty1.service.d/override.conf << 'EOF'
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin neuxon --noclear %I $TERM
EOF

# --------------------------------------------------------------------------
# 15. Set Ownership & Finalize Caches
# --------------------------------------------------------------------------
echo "[STAGE-03] Setting ownership of /home/neuxon ..."
chown -R neuxon:neuxon /home/neuxon
chmod 700 /home/neuxon

update-desktop-database /usr/share/applications 2>/dev/null || true
gtk-update-icon-cache /usr/share/icons/Papirus-Dark 2>/dev/null || true

apt-get clean
rm -rf /var/lib/apt/lists/*

echo "[STAGE-03] ============================================"
echo "[STAGE-03] Desktop environment installation completed"
echo "[STAGE-03] ============================================"
