# Neuxon OS

A lightweight Debian Bookworm (`arm64`) desktop distribution built for the
**Raspberry Pi 3 Model B+**, using the **labwc** Wayland compositor, **Waybar**,
**foot**, **fuzzel**, and **Neuxon Web** (a small GTK3 + WebKit2GTK browser).

[![Build Neuxon OS](https://github.com/myrxmayronstudios/nexus-os/actions/workflows/build-neuxon-os.yml/badge.svg)](https://github.com/myrxmayronstudios/nexus-os/actions/workflows/build-neuxon-os.yml)
[![Latest Release](https://img.shields.io/badge/release-latest-blue.svg)](https://github.com/myrxmayronstudios/nexus-os/releases/tag/latest)

---

## Download

Flashable images are built by GitHub Actions and published under
[Releases (`latest`)](https://github.com/myrxmayronstudios/nexus-os/releases/tag/latest):

- `Neuxon-OS-rpi3bplus-arm64.img.xz` — compressed SD card image (use with Raspberry Pi Imager or balenaEtcher)
- `Neuxon-OS-rpi3bplus-arm64.iso` — raw disk image
- `checksums.txt` — SHA-256 checksums

Default login: `neuxon` / `neuxon` (change it after first boot with `passwd`).

---

## Target Hardware

| Component | Spec |
| :--- | :--- |
| Board | Raspberry Pi 3 Model B+ |
| SoC | Broadcom BCM2837B0 (4x Cortex-A53 @ 1.4 GHz, `aarch64`) |
| Memory | 1 GB LPDDR2 + `zstd` ZRAM swap |
| GPU | VideoCore IV (`vc4-kms-v3d`, 128 MB CMA) |
| Storage | microSD card (8 GB minimum, 16–32 GB recommended; rootfs auto-expands on first boot) |

---

## What Is Included

### Base System (`neuxon-os/stage-neuxon/01-base-system`)
- Debian Bookworm `arm64` bootstrapped via `debootstrap` with Raspberry Pi kernel and firmware from `archive.raspberrypi.com`
- Single-device `zstd` ZRAM swap (`zram-setup.sh`), `ondemand` CPU governor (`neuxon-performance.service`)
- Networking via NetworkManager (`nmcli` / `nmtui`), NTP time sync via `systemd-timesyncd`
- PipeWire audio stack (`pipewire`, `pipewire-pulse`, `pipewire-alsa`, `wireplumber`, `pavucontrol`, `alsa-utils`)
- Filesystem & desktop plumbing: `gvfs`, `udisks2`, `exfatprogs`, `ntfs-3g`, `lxpolkit`, `xdg-desktop-portal-wlr`/`gtk`, `swayidle`
- First-boot root partition expansion (`neuxon-expand-root.service`)

### Desktop & Custom Tools (`neuxon-os/config/desktop`)
- **Compositor & Shell:** `labwc`, `waybar` (top taskbar + bottom dock), `fuzzel` app menu, `mako` notifications, `swaybg`, `swaylock`, `foot` terminal
- **Neuxon Web (`neuxon-web`):** Custom lightweight GTK3 + WebKit2GTK 4.1 browser with tabs, omnibox search, bookmarks, history, downloads (`~/Downloads`), content-filter ad/tracker blocking toggle, optional dark-page CSS, private windows, and internal `neuxon://` pages (`start`, `bookmarks`, `history`, `downloads`, `settings`). Chromium remains available as a fallback (`neuxon-browser --chromium <url>`).
- **System Apps:**
  - `neuxon-calc` — GTK3 calculator (with curses fallback) using a safe AST expression evaluator (no `eval()`)
  - `neuxon-notes` — GTK3 text editor (undo/redo, find, word wrap, save prompts)
  - `neuxon-settings` — 8-tab GTK3 control center (Wi-Fi, audio, display/wallpaper, widgets/idle, system/timezone/governor, storage/USB eject/trash, account/SSH, diagnostics)
  - `neuxon-power` — session dialog (lock, reload desktop, logout, reboot, shutdown, diagnostics)
  - `neuxon-files` — PCManFM wrapper with terminal fallback (`mc` / `yazi`)
  - `neuxon-doctor` — config validator/repair helper (XML/JSONC checks, golden template recovery, panel watchdog)
  - `neuxon-layout` — adapts desktop widget placement and font size to the connected display (`1920x1080` down to `800x480`)
- **CLI Tools (`stage-neuxon/02-github-apps`):** `fastfetch`, `starship`, `zellij`, `zoxide`, `fzf`, `bat`, `eza`, `fd`, `rg`, `yazi`, `hx`, `micro`, `lazygit`, `lazydocker`, `btop`, `btm`, `cmus`, `croc`, `gum`

### Common Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `Win+Space` / `Win+S` | Toggle application menu (`fuzzel`) |
| `Win+Enter` / `Ctrl+Alt+T` | Open terminal (`foot`) |
| `Win+E` | File manager |
| `Win+N` | Notes editor |
| `Win+I` | Settings |
| `Win+L` | Lock screen |
| `Win+P` / `Ctrl+Alt+Delete` | Power dialog |
| `Win+Arrows` | Snap left/right, maximize, minimize |
| `Alt+Tab` | Switch windows |
| `Alt+F4` / `Win+Q` | Close active window |
| `Ctrl+Shift+Esc` | System monitor (`btop`) |
| `Win+1..4` | Switch workspaces 1–4 |
| `Print` / `Win+Shift+S` | Full / area screenshot |

---

## Flashing

1. Open [Raspberry Pi Imager](https://www.raspberrypi.com/software/) (or balenaEtcher).
2. Select **Raspberry Pi 3** → **Use custom** → `Neuxon-OS-rpi3bplus-arm64.img.xz`.
3. Select your microSD card (**double-check** it is not your system drive).
4. Click **No** on OS customization (Neuxon OS provides its own user and desktop configuration).
5. Write and wait for verification.

---

## Building from Source

### Raspberry Pi Image (`neuxon-os/`)

Builds run automatically in GitHub Actions (`.github/workflows/build-neuxon-os.yml`), or locally via Docker / Debian host:

```bash
cd neuxon-os
sudo ./build.sh
# or with Docker:
./build-local-docker.sh
```

Output is written to `neuxon-os/output/`.

### Updating an Existing Install In-Place

```bash
sudo bash apply-neuxon-v5.sh
```

---

## Repository Layout

```
.
├── .github/workflows/build-neuxon-os.yml   CI image build & release workflow
├── apply-neuxon-v5.sh                      In-place desktop config & script installer
├── neuxon-os/                              Raspberry Pi 3B+ Debian ARM64 OS build
│   ├── build.sh                            Build orchestrator
│   ├── build-local-docker.sh               Docker wrapper for local builds
│   ├── config/
│   │   ├── boot/                           config.txt and cmdline.txt
│   │   ├── branding/                       os-release, motd, fastfetch, plymouth, wallpapers
│   │   ├── desktop/                        labwc, waybar, foot, fuzzel, gtk, neuxon-* tools
│   │   ├── system/                         sysctl, zram, services, root expansion
│   │   └── user/                           Default user setup
│   ├── scripts/                            Image/ISO creation & syntax validation
│   └── stage-neuxon/                       Chroot build stages (00-bootstrap .. 05-finalize)
├── neuxon-kernel/                          Separate experimental x86_64 Rust kernel prototype
└── simulator/                              Standalone HTML/JS desktop mockup (simulator/index.html)
```

---

## Notes on Other Directories

- **`neuxon-kernel/`** is a separate experimental `#![no_std]` Rust `x86_64` kernel prototype. It is **not** used by the Raspberry Pi 3B+ Linux image (`neuxon-os/`).
- **`simulator/index.html`** is a standalone browser mockup for previewing the desktop aesthetic without hardware.

---

## License

MIT License. See [neuxon-os/LICENSE](neuxon-os/LICENSE).
