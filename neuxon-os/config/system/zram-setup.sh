#!/usr/bin/env bash
# ============================================================================
# Neuxon OS v5.1 - Single-Device Multi-Stream ZRAM Configuration
# Optimized for Raspberry Pi 3B+ (1GB LPDDR2, 4x Cortex-A53)
# Uses a single /dev/zram0 device (modern kernels parallelize compression
# across all CPU cores internally with zero swap fragmentation).
# ============================================================================
set -euo pipefail

echo "=== Neuxon OS ZRAM Setup ==="

# Load zram module cleanly (ignore if built into kernel or already loaded)
if [ ! -e /sys/block/zram0 ]; then
    modprobe zram num_devices=1 2>/dev/null || modprobe zram 2>/dev/null || true
fi

if [ ! -b /dev/zram0 ]; then
    echo "[WARN] /dev/zram0 not available; skipping ZRAM setup."
    exit 0
fi

# Skip if already active as swap
if swapon --show=NAME --noheadings 2>/dev/null | grep -qx '/dev/zram0'; then
    echo "[OK] /dev/zram0 is already active."
    exit 0
fi

SYSFS="/sys/block/zram0"
DEVICE="/dev/zram0"

# Reset device if previously configured
echo 1 > "${SYSFS}/reset" 2>/dev/null || true

# Select best available compression algorithm (zstd > lz4 > lzo-rle > lzo)
COMP_ALGO=""
if [ -f "${SYSFS}/comp_algorithm" ]; then
    AVAIL=$(cat "${SYSFS}/comp_algorithm" 2>/dev/null || true)
    for algo in zstd lz4 lzo-rle lzo; do
        if echo " ${AVAIL} " | grep -qE " \[?${algo}\]? "; then
            if echo "${algo}" > "${SYSFS}/comp_algorithm" 2>/dev/null; then
                COMP_ALGO="${algo}"
                break
            fi
        fi
    done
fi
echo "[INFO] Compression algorithm: ${COMP_ALGO:-kernel-default}"

# Allocate 100% of physical RAM as virtual zstd swap pool
TOTAL_MEM_KB=$(awk '/^MemTotal:/ { print $2 }' /proc/meminfo)
ZRAM_BYTES=$(( TOTAL_MEM_KB * 1024 ))
echo "[INFO] Physical RAM: $(( TOTAL_MEM_KB / 1024 )) MB"
echo "[INFO] ZRAM disksize: $(( ZRAM_BYTES / 1024 / 1024 )) MB"

echo "${ZRAM_BYTES}" > "${SYSFS}/disksize"

# Limit memory streams to CPU count if supported (older kernels ignore)
if [ -f "${SYSFS}/max_comp_streams" ]; then
    NCPU=$(nproc 2>/dev/null || echo 4)
    echo "${NCPU}" > "${SYSFS}/max_comp_streams" 2>/dev/null || true
fi

mkswap -L "neuxon-zram" "${DEVICE}" > /dev/null 2>&1
swapon -p 100 "${DEVICE}"
echo "[OK] ${DEVICE} active ($(( ZRAM_BYTES / 1024 / 1024 )) MB, ${COMP_ALGO:-default}, priority 100)"

# Apply ZRAM-friendly VM settings
sysctl -w vm.swappiness=100 > /dev/null 2>&1 || true
sysctl -w vm.page-cluster=0 > /dev/null 2>&1 || true
sysctl -w vm.vfs_cache_pressure=50 > /dev/null 2>&1 || true

echo "=== ZRAM setup complete ==="
