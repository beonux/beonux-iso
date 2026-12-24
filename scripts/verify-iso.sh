#!/usr/bin/env bash
# verify-iso.sh: Verify a built Beonux Live ISO (.iso, .sha256, optional .sig, size bounds & UEFI boot catalog).
set -euo pipefail

MAX_BYTES=$((8 * 1024 * 1024 * 1024))
ISO_PATH=""
SIG_PATH=""
PUBKEY=""
CHECK_BOOT=1

usage() {
    cat <<'EOF'
Usage: verify-iso.sh <ISO_PATH> [--sig FILE] [--pubkey TRUSTED_RELEASE_KEY] [--no-boot-check]
  Verifies SHA-256 checksum (<ISO_PATH>.sha256), size (< 8 GiB USB ceiling),
  optional GPG detached signature, and El Torito UEFI boot catalog (if xorriso is installed).
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --pubkey) PUBKEY="${2:?--pubkey requires a file}"; shift 2 ;;
        --sig) SIG_PATH="${2:?--sig requires a file}"; shift 2 ;;
        --no-boot-check) CHECK_BOOT=0; shift ;;
        -h|--help) usage; exit 0 ;;
        -*) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 1 ;;
        *)
            if [ -z "$ISO_PATH" ]; then
                ISO_PATH="$1"
            else
                printf 'Unexpected argument: %s\n' "$1" >&2; exit 1
            fi
            shift
            ;;
    esac
done

if [ -z "$ISO_PATH" ] || [ ! -f "$ISO_PATH" ]; then
    printf '[verify-iso] ISO file not found: %s\n' "${ISO_PATH:-<none>}" >&2
    exit 1
fi

ISO_DIR="$(cd "$(dirname "$ISO_PATH")" && pwd)"
ISO_NAME="$(basename "$ISO_PATH")"
SHA_FILE="${ISO_PATH}.sha256"

if [ ! -f "$SHA_FILE" ]; then
    printf '[verify-iso] Missing checksum file: %s\n' "$SHA_FILE" >&2
    exit 1
fi

SIZE_BYTES="$(wc -c < "$ISO_PATH")"
if [ "$SIZE_BYTES" -le 0 ] || [ "$SIZE_BYTES" -gt "$MAX_BYTES" ]; then
    printf '[verify-iso] ISO size out of bounds: %s bytes (must be 1..%s)\n' "$SIZE_BYTES" "$MAX_BYTES" >&2
    exit 1
fi

digest=$(awk -v name="$ISO_NAME" 'NF == 2 && ($2 == name || $2 == "*" name) {print $1}' "$SHA_FILE")
[[ "$digest" =~ ^[[:xdigit:]]{64}$ ]] || { echo "Missing or ambiguous checksum for $ISO_NAME." >&2; exit 1; }
(cd "$ISO_DIR" && printf '%s  %s\n' "$digest" "$ISO_NAME" | sha256sum -c -)
echo "[verify-iso] SHA-256 verified (${SIZE_BYTES} bytes)."

if [ -n "$PUBKEY" ] || [ -n "$SIG_PATH" ] || [ -f "${ISO_PATH}.sig" ]; then
    SIG="${SIG_PATH:-${ISO_PATH}.sig}"
    if ! command -v gpg >/dev/null 2>&1; then
        printf '[verify-iso] gpg not installed; cannot verify %s\n' "$SIG" >&2
        exit 1
    fi
    if [[ -n "$PUBKEY" ]]; then
        keyhome=$(mktemp -d)
        trap 'rm -rf "$keyhome"' EXIT
        gpg --batch --homedir "$keyhome" --import "$PUBKEY"
        gpg --batch --homedir "$keyhome" --verify "$SIG" "$ISO_PATH"
    else
        gpg --verify "$SIG" "$ISO_PATH"
    fi
    echo "[verify-iso] GPG signature verified: ${SIG}"
fi

if [ "$CHECK_BOOT" -eq 1 ] && command -v xorriso >/dev/null 2>&1; then
    if xorriso -indev "$ISO_PATH" -report_el_torito plain 2>/dev/null | grep -qi 'El Torito'; then
        echo "[verify-iso] El Torito UEFI/BIOS boot catalog present."
    else
        printf '[verify-iso] Warning: El Torito boot catalog not detected in %s\n' "$ISO_NAME" >&2
        exit 1
    fi
fi

echo "[verify-iso] All checks passed for ${ISO_NAME}."
