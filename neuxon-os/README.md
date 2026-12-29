# Neuxon OS (`neuxon-os/`)

Debian Bookworm `arm64` image builder for the **Raspberry Pi 3 Model B+**
(BCM2837B0, 4x Cortex-A53 @ 1.4 GHz, 1 GB LPDDR2, VideoCore IV `vc4-kms-v3d`).

The image is assembled with `debootstrap` and QEMU user-mode emulation, then
packaged into `Neuxon-OS-rpi3bplus-arm64.img.xz` and `.iso` with SHA-256 checksums.

---

## Components

- **Base OS:** Debian Bookworm `arm64` + kernel/firmware from `archive.raspberrypi.com`
- **Memory:** Single-device `zstd` ZRAM swap (fallback `lz4`/`lzo-rle`/`lzo`), `vm.swappiness=100`
- **Networking & Time:** NetworkManager (`nmcli`/`nmtui`), `systemd-timesyncd`
- **Audio:** PipeWire (`pipewire-pulse`, `pipewire-alsa`, `wireplumber`, `pavucontrol`, `alsa-utils`)
- **Desktop:** `labwc`, `waybar`, `fuzzel`, `foot`, `mako`, `swaybg`, `swaylock`, `swayidle`
- **Browser:** `neuxon-web` (GTK3 + WebKit2GTK 4.1) with Chromium fallback (`neuxon-browser --chromium`)
- **File Manager & Editors:** `pcmanfm`, `neuxon-notes` (GTK3), `micro`, `helix`, `mc`, `yazi`
- **Utilities:** `neuxon-calc`, `neuxon-settings`, `neuxon-power`, `neuxon-doctor`, `neuxon-layout`, `btop`, `btm`, `fastfetch`, `imv`, `zathura`, `mpv`, `cmus`

---

## Building

### GitHub Actions
Push to `main` to run `.github/workflows/build-neuxon-os.yml`. Outputs are uploaded as
workflow artifacts and published to the `latest` release tag.

### Local Docker build
```bash
cd neuxon-os
chmod +x build-local-docker.sh
./build-local-docker.sh
```

### Debian / Ubuntu host build
```bash
cd neuxon-os
chmod +x build.sh
sudo ./build.sh
```

---

## Flashing

Use Raspberry Pi Imager or balenaEtcher with `Neuxon-OS-rpi3bplus-arm64.img.xz`, or `dd`:

```bash
xz -dk output/Neuxon-OS-rpi3bplus-arm64.img.xz
sudo dd if=output/Neuxon-OS-rpi3bplus-arm64.img of=/dev/sdX bs=4M status=progress conv=fsync
```

Verify the target block device before running `dd`.

---

## Directory Layout

```
neuxon-os/
├── config/
│   ├── boot/            cmdline.txt, config.txt
│   ├── branding/        os-release, motd, issue, fastfetch, plymouth, wallpapers
│   ├── desktop/         labwc, waybar, foot, fuzzel, gtk, mako, micro, btop, neuxon-* scripts
│   ├── system/          disable-services.sh, zram-setup.sh, sysctl-neuxon.conf, expand-root
│   └── user/            setup-user.sh
├── scripts/             common.sh, create-image.sh, create-iso.sh, validate-syntax.py
├── stage-neuxon/        00-bootstrap .. 05-finalize chroot build scripts
├── build.sh
├── build-local-docker.sh
└── Dockerfile
```

---

## Default Credentials

| Field | Value |
| :--- | :--- |
| Username | `neuxon` |
| Password | `neuxon` |

Change the password on first login with `passwd`.

---

## License

MIT — see [LICENSE](LICENSE).
