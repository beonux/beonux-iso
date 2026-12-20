#!/usr/bin/env bash
# Zero-dependency Python stdlib trace coverage gate for beonux-iso.
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
python3 - <<'PY'
import sys, trace, unittest
from pathlib import Path

tracer = trace.Trace(count=1, trace=0)
suite = unittest.TestLoader().discover("tests")
result = tracer.runfunc(unittest.TextTestRunner(verbosity=1).run, suite)
if not result.wasSuccessful():
    sys.exit(1)
counts = tracer.results().counts
targets = [Path("scripts/i18n_catalog.py").resolve(), Path("scripts/observability.py").resolve()]
for tgt in targets:
    hits = sum(1 for (fn, _ln), c in counts.items() if Path(fn).resolve() == tgt and c > 0)
    if hits == 0:
        print(f"[coverage] FAIL: zero statements executed in {tgt}", file=sys.stderr)
        sys.exit(1)
    print(f"[coverage] {tgt.name}: {hits} statements executed")
print("[coverage] PASS: all tests and owned modules verified.")
PY
