#!/usr/bin/env bash
# ============================================================================
# neuxon-expand-root.sh — Expand root partition to 100% of SD card on first boot
# Uses growpart (cloud-guest-utils) with parted and sfdisk fallbacks, and
# only disables the service after verifying expansion succeeded or is unneeded.
# ============================================================================
set -euo pipefail

LOG="/var/log/neuxon-expand-root.log"
log() {
    echo "[NEUXON-INIT] $*" | tee -a "${LOG}" 2>/dev/null || echo "[NEUXON-INIT] $*"
}

ROOT_DEV="$(findmnt -n -o SOURCE / || true)"
if [[ -z "${ROOT_DEV}" ]]; then
    log "Could not determine root device; exiting."
    exit 0
fi

DISK_DEV=""
PART_NUM=""
if [[ "${ROOT_DEV}" =~ ^/dev/(mmcblk[0-9]+)p([0-9]+)$ ]]; then
    DISK_DEV="/dev/${BASH_REMATCH[1]}"
    PART_NUM="${BASH_REMATCH[2]}"
elif [[ "${ROOT_DEV}" =~ ^/dev/(nvme[0-9]+n[0-9]+)p([0-9]+)$ ]]; then
    DISK_DEV="/dev/${BASH_REMATCH[1]}"
    PART_NUM="${BASH_REMATCH[2]}"
elif [[ "${ROOT_DEV}" =~ ^/dev/([a-z]+)([0-9]+)$ ]]; then
    DISK_DEV="/dev/${BASH_REMATCH[1]}"
    PART_NUM="${BASH_REMATCH[2]}"
fi

if [[ -z "${DISK_DEV}" ]] || [[ ! -b "${DISK_DEV}" ]] || [[ -z "${PART_NUM}" ]]; then
    log "Unsupported root device '${ROOT_DEV}'; skipping resize."
    systemctl disable neuxon-expand-root.service 2>/dev/null || true
    exit 0
fi

# Check if partition already fills >= 95% of disk (no need to touch table)
DISK_BYTES=$(blockdev --getsize64 "${DISK_DEV}" 2>/dev/null || echo 0)
PART_BYTES=$(blockdev --getsize64 "${ROOT_DEV}" 2>/dev/null || echo 0)
PART_START_SECT=$(cat "/sys/class/block/$(basename "${ROOT_DEV}")/start" 2>/dev/null || echo 0)
PART_START_BYTES=$(( PART_START_SECT * 512 ))
AVAIL_BYTES=$(( DISK_BYTES - PART_START_BYTES ))

if [[ ${AVAIL_BYTES} -gt 0 ]] && [[ $(( PART_BYTES * 100 / AVAIL_BYTES )) -ge 95 ]]; then
    log "Root partition ${ROOT_DEV} already fills >=95% of ${DISK_DEV}; ensuring filesystem fits."
    resize2fs "${ROOT_DEV}" >> "${LOG}" 2>&1 || true
    systemctl disable neuxon-expand-root.service 2>/dev/null || true
    exit 0
fi

log "Expanding ${ROOT_DEV} on ${DISK_DEV} (partition ${PART_NUM})..."
RESIZED=0

if command -v growpart >/dev/null 2>&1; then
    if growpart "${DISK_DEV}" "${PART_NUM}" >> "${LOG}" 2>&1; then
        RESIZED=1
    else
        log "growpart exited non-zero; trying fallback..."
    fi
fi

if [[ ${RESIZED} -eq 0 ]] && command -v sfdisk >/dev/null 2>&1; then
    if echo ", +" | sfdisk --no-reread -N "${PART_NUM}" "${DISK_DEV}" >> "${LOG}" 2>&1; then
        RESIZED=1
    else
        log "sfdisk exited non-zero; trying parted fallback..."
    fi
fi

if [[ ${RESIZED} -eq 0 ]] && command -v parted >/dev/null 2>&1; then
    if parted -s ---pretend-input-tty "${DISK_DEV}" resizepart "${PART_NUM}" 100% >> "${LOG}" 2>&1; then
        RESIZED=1
    fi
fi

if [[ ${RESIZED} -eq 1 ]]; then
    partx -u "${DISK_DEV}" >> "${LOG}" 2>&1 || partprobe "${DISK_DEV}" >> "${LOG}" 2>&1 || true
    sleep 1
    if resize2fs "${ROOT_DEV}" >> "${LOG}" 2>&1; then
        log "SUCCESS: Root filesystem expanded to fill ${DISK_DEV}."
        systemctl disable neuxon-expand-root.service 2>/dev/null || true
    else
        log "WARNING: resize2fs failed on ${ROOT_DEV}; will retry on next boot."
    fi
else
    log "WARNING: Partition table resize tools failed; keeping service enabled for retry."
fi
