#!/usr/bin/env bash
# CachyOS-Live-ISO compatible QEMU UEFI live-boot tester
set -euo pipefail
exec "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/test-iso-qemu.sh" "$@"
