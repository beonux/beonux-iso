#!/usr/bin/env bash
# test-iso-qemu.sh: Boot a Beonux Live ISO in UEFI QEMU without attaching any host disk.
set -euo pipefail

ISO_PATH=""
RAM_MB="4096"
CPUS="4"
DRY_RUN=0

usage() {
    cat <<'EOF'
Usage: test-iso-qemu.sh --iso <path.iso> [--ram MB] [--cpus N] [--dry-run]
  Boots the Live ISO under OVMF UEFI with VirtIO-GPU and zero writable host drives
  to verify read-only live boot before bare-metal testing.
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --iso) ISO_PATH="${2:?--iso requires a file}"; shift 2 ;;
        --ram) RAM_MB="${2:?--ram requires MB}"; shift 2 ;;
        --cpus) CPUS="${2:?--cpus requires count}"; shift 2 ;;
        --dry-run) DRY_RUN=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 1 ;;
    esac
done

if [ -z "$ISO_PATH" ] || [ ! -f "$ISO_PATH" ]; then
    printf '[test-iso-qemu] ISO not found: %s\n' "${ISO_PATH:-<none>}" >&2
    exit 1
fi

OVMF_CODE=""
for cand in \
    /usr/share/edk2/x64/OVMF_CODE.4m.fd \
    /usr/share/edk2/x64/OVMF_CODE.fd \
    /usr/share/OVMF/OVMF_CODE_4M.fd \
    /usr/share/OVMF/OVMF_CODE.fd; do
    if [ -f "$cand" ]; then
        OVMF_CODE="$cand"
        break
    fi
done

CMD=(
    qemu-system-x86_64
    -enable-kvm
    -cpu host
    -smp "$CPUS"
    -m "$RAM_MB"
    -machine q35
    -device virtio-vga-gl
    -display "gtk,gl=on"
    -cdrom "$ISO_PATH"
    -boot d
    -netdev "user,id=net0"
    -device "virtio-net-pci,netdev=net0"
)

if [ -n "$OVMF_CODE" ]; then
    CMD+=(-drive "if=pflash,format=raw,readonly=on,file=${OVMF_CODE}")
fi

if [ "$DRY_RUN" -eq 1 ]; then
    printf '[test-iso-qemu] [dry-run] %s\n' "${CMD[*]}"
    exit 0
fi

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
    echo "[test-iso-qemu] qemu-system-x86_64 not installed." >&2
    exit 1
fi

exec "${CMD[@]}"
