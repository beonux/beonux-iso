#!/usr/bin/env bash
# Beonux Live ISO Builder (modelled on CachyOS-Live-ISO: sudo ./scripts/buildiso.sh -p desktop -v -w)
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROFILE="desktop"
VERBOSE=""
WORK_DIR="/tmp/beonux-archiso-work"
OUT_DIR="${ROOT_DIR}/out"
OFFLINE_IMAGES_DIR="${BEONUX_OFFLINE_IMAGES_DIR:-}"

PUBLIC_KEY="${BEONUX_RELEASE_PUBKEY:-}"
ONLINE_PREVIEW=0
TIER=beonux-v3
T2_MIRRORLIST=""

usage() {
    cat <<'EOF'
Usage: sudo ./scripts/buildiso.sh [-p desktop] [-v] [-w WORK_DIR] [-o OUT_DIR] [-i OFFLINE_IMAGES_DIR -k RELEASE_PUBLIC_KEY -t TIER | -n]
  -p PROFILE            ISO profile (default: desktop)
  -v                    Verbose mkarchiso output
  -w WORK_DIR           mkarchiso work directory (default: /tmp/beonux-archiso-work)
  -o OUT_DIR            Output directory for .iso and .sha256 (default: ./out)
  -m SIGNED_MIRRORLIST  Pacman Server entries for a trusted Apple T2 package mirror
  -n                    Build an online-only development preview
  -t TIER               beonux-v3 (default) or beonux-znver4
  -k RELEASE_PUBLIC_KEY Public key from the trusted release signer
  -i OFFLINE_IMAGES_DIR Directory containing signed tier .raw.zst, SHA256SUMS, and signature
EOF
}

while getopts "p:vw:o:i:k:t:m:nh" opt; do
    case "$opt" in
        p) PROFILE="$OPTARG" ;;
        v) VERBOSE="-v" ;;
        w) WORK_DIR="$OPTARG" ;;
        o) OUT_DIR="$OPTARG" ;;
        m) T2_MIRRORLIST="$OPTARG" ;;
        t) TIER="$OPTARG" ;;
        k) PUBLIC_KEY="$OPTARG" ;;
        n) ONLINE_PREVIEW=1 ;;
        i) OFFLINE_IMAGES_DIR="$OPTARG" ;;
        h) usage; exit 0 ;;
        *) usage >&2; exit 1 ;;
    esac
done

if [[ "$ONLINE_PREVIEW" == 0 && ( -z "$OFFLINE_IMAGES_DIR" || ! -s "$PUBLIC_KEY" ) ]]; then
    echo "Production media requires -i IMAGE_DIRECTORY and -k TRUSTED_PUBLIC_KEY." >&2
    exit 1
fi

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
if [[ -n "$T2_MIRRORLIST" ]]; then
    awk '
        NR == FNR {
            if ($0 ~ /^[[:space:]]*(#.*)?$/) next
            if ($0 !~ /^Server[[:space:]]*=[[:space:]]*https:\/\/[^[:space:]]+$/) exit 1
            servers = servers $0 "\n"
            next
        }
        /^\[/ { t2 = ($0 == "[arch-mact2]") }
        t2 && /^Server[[:space:]]*=/ { printf "%s", servers; replaced=1; next }
        {print}
        END {if (!servers || !replaced) exit 1}
    ' "$T2_MIRRORLIST" "$STAGE_DIR/pacman.conf" > "$STAGE_DIR/pacman.signed" || {
        echo "Expected HTTPS Server entries for the T2 package mirror." >&2
        exit 1
    }
    mv "$STAGE_DIR/pacman.signed" "$STAGE_DIR/pacman.conf"
fi
mkdir -p "${STAGE_DIR}/airootfs/usr/share/beonux/shell" "${STAGE_DIR}/airootfs/usr/local/bin"

bash "${ROOT_DIR}/scripts/stage-desktop.sh" "${ROOT_DIR}/.." "${STAGE_DIR}/airootfs" "$OFFLINE_IMAGES_DIR" "$PUBLIC_KEY" "$TIER"

# Sync beonux-install & beonux-hwcheck from this repo, plus beonux-upgrade / beonux-ctl if built
install -Dm0755 "${ROOT_DIR}/bin/beonux-install" "${STAGE_DIR}/airootfs/usr/local/bin/beonux-install"
install -Dm0755 "${ROOT_DIR}/bin/beonux-hwcheck" "${STAGE_DIR}/airootfs/usr/local/bin/beonux-hwcheck"
if [ -x "${ROOT_DIR}/../beonux-upgrade/target/release/beonux-upgrade" ]; then
    install -Dm0755 "${ROOT_DIR}/../beonux-upgrade/target/release/beonux-upgrade" \
        "${STAGE_DIR}/airootfs/usr/local/bin/beonux-upgrade"
fi
if [ -x "${ROOT_DIR}/../beonux-upgrade/bin/beonux-update" ]; then
    install -Dm0755 "${ROOT_DIR}/../beonux-upgrade/bin/beonux-update" \
        "${STAGE_DIR}/airootfs/usr/local/bin/beonux-update"
fi
if [ -x "${ROOT_DIR}/../beonux-core/cli/beonux-ctl/target/release/beonux-ctl" ]; then
    install -Dm0755 "${ROOT_DIR}/../beonux-core/cli/beonux-ctl/target/release/beonux-ctl" \
        "${STAGE_DIR}/airootfs/usr/local/bin/beonux-ctl"
fi

mkdir -p "$OUT_DIR" "$WORK_DIR"
# shellcheck disable=SC2086
build_out=$(mktemp -d "$OUT_DIR/.beonux-build.XXXXXX")
trap 'rm -rf "$STAGE_DIR" "$build_out"' EXIT
build_work=$(mktemp -d "$WORK_DIR/beonux-$TIER.XXXXXX")
trap 'rm -rf "$STAGE_DIR" "$build_out" "$build_work"' EXIT
mkarchiso ${VERBOSE} -w "$build_work" -o "$build_out" "$STAGE_DIR"
shopt -s nullglob
images=("$build_out"/beonux-desktop-*.iso)
[[ ${#images[@]} == 1 ]] || { echo "Expected exactly one generated ISO." >&2; exit 1; }
name=${images[0]##*/}
if [[ "$ONLINE_PREVIEW" == 0 ]]; then name="${name%.iso}-$TIER.iso"; fi
(cd "$build_out" && sha256sum "${images[0]##*/}") | awk -v name="$name" '{print $1 "  " name}' > "$build_out/checksum"
mv "${images[0]}" "$OUT_DIR/$name"
mv "$build_out/checksum" "$OUT_DIR/$name.sha256"
echo "[buildiso] Built: $OUT_DIR/$name"
