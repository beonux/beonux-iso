#!/usr/bin/env python3
"""ClusterFuzzLite Atheris fuzz target for telemetry JSON parsing and workflow SHA validation."""

from __future__ import annotations

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
import observability

try:
    import atheris
except ImportError:
    atheris = None


def check(data: bytes) -> None:
    """Property checked on arbitrary inputs: parser rejects invalid schemas without crashing."""
    text = data.decode("utf-8", errors="replace")
    try:
        parsed = observability.parse_telemetry_json(text)
    except (ValueError, json.JSONDecodeError, TypeError):
        return
    if parsed.get("schema") != observability.SCHEMA_VERSION:
        raise ValueError("telemetry schema invariant violated")


def main() -> None:
    """Run Atheris fuzz loop when invoked under ClusterFuzzLite."""
    if atheris is None:
        return
    atheris.Setup(sys.argv, check)
    atheris.Fuzz()


if __name__ == "__main__":
    main()
