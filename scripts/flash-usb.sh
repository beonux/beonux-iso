#!/usr/bin/env bash
# flash-usb.sh: Safely verify and flash a Beonux Live ISO to a removable 8 GB+ USB drive.
set -euo pipefail

ISO_PATH=""
TARGET_DEV=""
PUBKEY=""
PREVIEW=0
DRY_RUN=0
YES=0

usage() {
    cat <<'EOF'
Usage: flash-usb.sh --iso <path.iso> --device </dev/sdX> [--pubkey TRUSTED_RELEASE_KEY | --unsigned-preview] [--dry-run] [--yes]
  Verifies <path.iso>.sha256 before writing, refuses non-removable disks,
  and flashes cleanly using dd (bs=4M status=progress oflag=sync).
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --unsigned-preview) PREVIEW=1; shift ;;
        --pubkey) PUBKEY="${2:?--pubkey requires a file}"; shift 2 ;;
        --iso) ISO_PATH="${2:?--iso requires a file}"; shift 2 ;;
        --device) TARGET_DEV="${2:?--device requires a block device}"; shift 2 ;;
        --dry-run) DRY_RUN=1; shift ;;
        --yes) YES=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 1 ;;
    esac
done

if [ -z "$ISO_PATH" ] || [ ! -f "$ISO_PATH" ]; then
    printf '[flash-usb] ISO not found: %s\n' "${ISO_PATH:-<none>}" >&2
    exit 1
fi

if [[ -z "$PUBKEY" && "$DRY_RUN" == 0 && "$PREVIEW" == 0 ]]; then
    echo "Supply --pubkey to authenticate release media, or --unsigned-preview for a local development build." >&2
    exit 1
fi
args=("$ISO_PATH" --no-boot-check)
if [[ -n "$PUBKEY" ]]; then args+=(--pubkey "$PUBKEY"); fi
bash "$(dirname "$0")/verify-iso.sh" "${args[@]}"

if [ -z "$TARGET_DEV" ]; then
    printf '[flash-usb] --device </dev/sdX> is required.\n' >&2
    exit 1
fi

if [ "$DRY_RUN" -eq 1 ]; then
    echo "[flash-usb] [dry-run] Verified ${ISO_PATH}; would flash to ${TARGET_DEV} after removable-device check."
    exit 0
fi

if [ ! -b "$TARGET_DEV" ]; then
    printf '[flash-usb] Not a block device: %s\n' "$TARGET_DEV" >&2
    exit 1
fi

DEV_BASE="$(basename "$(readlink -f "$TARGET_DEV")")"
RM_FLAG="$(cat "/sys/block/${DEV_BASE}/removable" 2>/dev/null || echo 0)"
if [ "$RM_FLAG" != "1" ]; then
    printf '[flash-usb] Refusing to flash %s: not marked removable (/sys/block/%s/removable=%s).\n' "$TARGET_DEV" "$DEV_BASE" "$RM_FLAG" >&2
    exit 1
fi

if [ "$YES" -ne 1 ]; then
    printf 'ALL DATA ON %s WILL BE ERASED. Type YES to continue: ' "$TARGET_DEV"
    read -r CONFIRM
    if [ "$CONFIRM" != "YES" ]; then
        echo "Aborted."
        exit 1
    fi
fi

dd if="$ISO_PATH" of="$TARGET_DEV" bs=4M status=progress oflag=sync
sync
echo "[flash-usb] Successfully flashed ${ISO_PATH} to ${TARGET_DEV}."
