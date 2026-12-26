#!/usr/bin/env python3
"""ClusterFuzzLite Atheris fuzz target for i18n locale resolution and SHA256SUMS validation."""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
import i18n_catalog

try:
    import atheris
except ImportError:
    atheris = None


def check(data: bytes) -> None:
    """Property checked on arbitrary byte inputs: panic-free and traversal-proof."""
    text = data.decode("utf-8", errors="replace")
    loc = i18n_catalog.resolve_locale(text)
    assert loc in i18n_catalog.LOCALES
    rendered = i18n_catalog.translate(loc, "status_ok", text[:64])
    assert isinstance(rendered, str) and len(rendered) > 0
    try:
        entries = i18n_catalog.validate_sha256_manifest(text)
    except ValueError:
        return
    for digest, filename in entries:
        assert len(digest) == 64
        assert ".." not in filename and "/" not in filename and "\\" not in filename


def main() -> None:
    """Run Atheris fuzz loop when invoked under ClusterFuzzLite."""
    if atheris is None:
        return
    atheris.Setup(sys.argv, check)
    atheris.Fuzz()


if __name__ == "__main__":
    main()
