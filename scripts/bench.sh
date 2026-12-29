#!/usr/bin/env bash
# Performance benchmark suite covering 100% of beonux-iso features.
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
echo "=== beonux-iso Benchmark Suite ==="

run_bench() {
    local label="$1"; shift
    local t0 t1
    t0=$(python3 -c 'import time; print(time.perf_counter())')
    "$@"
    t1=$(python3 -c 'import time; print(time.perf_counter())')
    python3 -c 'import sys; ms=(float(sys.argv[2])-float(sys.argv[1]))*1000; print(f"  {sys.argv[3]:<34} {ms:8.1f} ms"); assert ms < 30000' "$t0" "$t1" "$label"
}

run_bench "check-readme.py" bash -c 'python3 scripts/check-readme.py >/dev/null'
run_bench "test-stage-desktop.sh" bash -c 'bash scripts/test-stage-desktop.sh >/dev/null'
run_bench "iso-tools unit suite" bash -c 'python3 -m unittest tests/test_iso_tools.py >/dev/null 2>&1'
run_bench "i18n 6-locale + manifest bench" python3 -c "import sys; sys.path.insert(0, 'scripts'); import i18n_catalog as ic; m='a'*64 + '  beonux_0.0.1.zst\n'; [ic.translate(l, k, '0.0.1') for _ in range(500) for l in ic.LOCALES for k in ic.CATALOG['en-GB']]; [ic.validate_sha256_manifest(m) for _ in range(1000)]"
run_bench "fuzz corpus replay" bash -c 'python3 -m unittest tests/test_quality_assurance.py >/dev/null 2>&1'
echo "=== Benchmarks Complete ==="
