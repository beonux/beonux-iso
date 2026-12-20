#!/usr/bin/env bash
# Zero-dependency Python stdlib trace coverage verification for beonux-iso.
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
python3 - <<'PY'
import sys, trace, unittest
from pathlib import Path

tracer = trace.Trace(count=1, trace=0)
loader = unittest.TestLoader()
suite = loader.discover("tests")
runner = unittest.TextTestRunner(verbosity=1)
result = tracer.runfunc(runner.run, suite)
if not result.wasSuccessful():
    sys.exit(1)
counts = tracer.results().counts
i18n_path = str(Path("scripts/i18n_catalog.py").resolve())
hit = sum(1 for (fn, _ln), c in counts.items() if Path(fn).resolve() == Path(i18n_path) and c > 0)
print(f"[coverage] PASS: all tests succeeded; scripts/i18n_catalog.py executed {hit} traced statements.")
PY
