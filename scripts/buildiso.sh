#!/usr/bin/env bash
# Beonux Live ISO Builder (modelled on CachyOS-Live-ISO: sudo ./scripts/buildiso.sh -p desktop -v -w)
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROFILE="desktop"
VERBOSE=""
WORK_DIR="/tmp/beonux-archiso-work"
OUT_DIR="${ROOT_DIR}/out"
OFFLINE_IMAGES_DIR="${BEONUX_OFFLINE_IMAGES_DIR:-}"

usage() {
    cat <<'EOF'
Usage: sudo ./scripts/buildiso.sh [-p desktop] [-v] [-w WORK_DIR] [-o OUT_DIR] [-i OFFLINE_IMAGES_DIR]
  -p PROFILE            ISO profile (default: desktop)
  -v                    Verbose mkarchiso output
  -w WORK_DIR           mkarchiso work directory (default: /tmp/beonux-archiso-work)
  -o OUT_DIR            Output directory for .iso and .sha256 (default: ./out)
  -i OFFLINE_IMAGES_DIR Directory containing signed tier .raw.zst, SHA256SUMS, and signature
EOF
}

while getopts "p:vw:o:i:h" opt; do
    case "$opt" in
        p) PROFILE="$OPTARG" ;;
        v) VERBOSE="-v" ;;
        w) WORK_DIR="$OPTARG" ;;
        o) OUT_DIR="$OPTARG" ;;
        i) OFFLINE_IMAGES_DIR="$OPTARG" ;;
        h) usage; exit 0 ;;
        *) usage >&2; exit 1 ;;
    esac
done

if [ "$PROFILE" != "desktop" ]; then
    echo "[buildiso] Only 'desktop' profile (Niri + Beonux Shell) is supported." >&2
    exit 1
fi

for tool in mkarchiso mksquashfs xorriso grub-mkstandalone sha256sum; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "[buildiso] Missing required tool: ${tool} (install archiso mkinitcpio-archiso squashfs-tools grub)" >&2
        exit 1
    fi
done

if [ "$(id -u)" -ne 0 ]; then
    echo "[buildiso] Must be run as root (e.g. sudo ./scripts/buildiso.sh -p desktop -v -w)." >&2
    exit 1
fi

STAGE_DIR="$(mktemp -d /tmp/beonux-iso-stage.XXXXXX)"
trap 'rm -rf "$STAGE_DIR"' EXIT

cp -a "${ROOT_DIR}/archiso/." "${STAGE_DIR}/"
mkdir -p "${STAGE_DIR}/airootfs/usr/share/beonux/shell" "${STAGE_DIR}/airootfs/usr/local/bin"

bash "${ROOT_DIR}/scripts/stage-desktop.sh" "${ROOT_DIR}/.." "${STAGE_DIR}/airootfs" "$OFFLINE_IMAGES_DIR"

# Sync beonux-install & beonux-hwcheck from this repo, plus beonux-upgrade / beonux-ctl if built
install -Dm0755 "${ROOT_DIR}/bin/beonux-install" "${STAGE_DIR}/airootfs/usr/local/bin/beonux-install"
install -Dm0755 "${ROOT_DIR}/bin/beonux-hwcheck" "${STAGE_DIR}/airootfs/usr/local/bin/beonux-hwcheck"
if [ -n "$OFFLINE_IMAGES_DIR" ] && [ -f "${OFFLINE_IMAGES_DIR}/SHA256SUMS" ]; then
    mkdir -p "${STAGE_DIR}/beonux-images"
    cp -a "${OFFLINE_IMAGES_DIR}/." "${STAGE_DIR}/beonux-images/"
fi
if [ -x "${ROOT_DIR}/../beonux-upgrade/target/release/beonux-upgrade" ]; then
    install -Dm0755 "${ROOT_DIR}/../beonux-upgrade/target/release/beonux-upgrade" \
        "${STAGE_DIR}/airootfs/usr/local/bin/beonux-upgrade"
fi
if [ -x "${ROOT_DIR}/../beonux-upgrade/bin/beonux-update" ]; then
    install -Dm0755 "${ROOT_DIR}/../beonux-upgrade/bin/beonux-update" \
        "${STAGE_DIR}/airootfs/usr/local/bin/beonux-update"
fi
if [ -x "${ROOT_DIR}/../beonux-src/cli/beonux-ctl/target/release/beonux-ctl" ]; then
    install -Dm0755 "${ROOT_DIR}/../beonux-src/cli/beonux-ctl/target/release/beonux-ctl" \
        "${STAGE_DIR}/airootfs/usr/local/bin/beonux-ctl"
fi

mkdir -p "$OUT_DIR" "$WORK_DIR"
# shellcheck disable=SC2086
mkarchiso ${VERBOSE} -w "$WORK_DIR" -o "$OUT_DIR" "$STAGE_DIR"

ISO_FILE="$(ls -1t "${OUT_DIR}"/beonux-desktop-*.iso 2>/dev/null | head -n1 || true)"
if [ -n "$ISO_FILE" ]; then
    (cd "$(dirname "$ISO_FILE")" && sha256sum "$(basename "$ISO_FILE")" > "$(basename "$ISO_FILE").sha256")
    echo "[buildiso] Built: ${ISO_FILE}"
    echo "[buildiso] Checksum: ${ISO_FILE}.sha256"
fi
