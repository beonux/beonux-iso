#!/usr/bin/env bash
# CachyOS-Live-ISO compatible root entrypoint: sudo ./buildiso.sh -p desktop -v -w
set -euo pipefail
exec "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/buildiso.sh" "$@"
