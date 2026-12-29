#!/usr/bin/env python3
"""Comprehensive QA suite: 6-locale i18n, ClusterFuzzLite corpus replay, Lean 4, CI pinning & 100% docs."""

from __future__ import annotations

import ast
import glob
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
sys.path.insert(0, str(ROOT / "fuzz"))

import fuzz_i18n_and_manifest
import i18n_catalog


class TestQualityAssurance(unittest.TestCase):
    """Verify localization accuracy, fuzz invariants, Lean 4 proofs, CI pinning, and 100% docs."""

    def test_six_locale_i18n_completeness_and_placeholder_parity(self):
        """Verify all 6 locales have non-empty translations with identical placeholders."""
        self.assertEqual(len(i18n_catalog.LOCALES), 6)
        self.assertEqual(i18n_catalog.resolve_locale(None), "en-GB")
        self.assertEqual(i18n_catalog.resolve_locale("C"), "en-GB")
        for loc in i18n_catalog.LOCALES:
            self.assertEqual(i18n_catalog.resolve_locale(loc), loc)
            self.assertEqual(i18n_catalog.resolve_locale(i18n_catalog.POSIX_LOCALES[loc]), loc)

        base = i18n_catalog.CATALOG["en-GB"]
        for key, base_tpl in base.items():
            base_ph = i18n_catalog.extract_placeholders(base_tpl)
            for loc in i18n_catalog.LOCALES:
                tpl = i18n_catalog.CATALOG[loc][key]
                self.assertTrue(tpl.strip(), f"empty {loc}:{key}")
                self.assertNotRegex(tpl, r"(?<![-/.])\bbeonux\b(?!-[a-z])", f"the name in {loc}:{key}")
                self.assertEqual(i18n_catalog.extract_placeholders(tpl), base_ph, f"placeholder mismatch {loc}:{key}")
                rendered = i18n_catalog.translate(loc, key, "0.0.1")
                self.assertIn("0.0.1", rendered)

    def test_manifest_validator_and_fuzz_corpus_replay(self):
        """Verify SHA-256 manifest validator and replay every committed ClusterFuzzLite corpus seed."""
        valid = "a" * 64 + "  beonux_0.0.1.zst\n"
        self.assertEqual(i18n_catalog.validate_sha256_manifest(valid), [("a" * 64, "beonux_0.0.1.zst")])
        for bad in ("short  a.zst", "a" * 64 + "  ../escape.zst", "a" * 64 + "  /etc/passwd", "a" * 64):
            with self.assertRaises(ValueError):
                i18n_catalog.validate_sha256_manifest(bad)

        corpus_dir = ROOT / "fuzz/corpus/i18n_and_manifest"
        seeds = sorted(p for p in corpus_dir.iterdir() if p.is_file())
        self.assertGreaterEqual(len(seeds), 3)
        for seed in seeds:
            fuzz_i18n_and_manifest.check(seed.read_bytes())

        self.assertTrue((ROOT / ".clusterfuzzlite/Dockerfile").is_file())
        self.assertTrue((ROOT / ".clusterfuzzlite/build.sh").is_file())
        self.assertTrue((ROOT / ".clusterfuzzlite/project.yaml").is_file())

    def test_lean4_proofs_complete_and_sorry_free(self):
        """Verify Lean 4 project structure, theorems, zero sorry/admit/axiom, and CI workflow."""
        self.assertRegex((ROOT / "proofs/lean-toolchain").read_text(encoding="utf-8").strip(), r"^leanprover/lean4:v\d+\.\d+\.\d+$")
        lean_files = sorted(glob.glob(str(ROOT / "proofs/**/*.lean"), recursive=True))
        self.assertGreaterEqual(len(lean_files), 4)
        theorems = 0
        for lf in lean_files:
            src = Path(lf).read_text(encoding="utf-8")
            self.assertNotRegex(src, r"\b(sorry|admit|axiom)\b", f"forbidden escape in {lf}")
            theorems += len(re.findall(r"^\s*theorem\s+\w+", src, re.MULTILINE))
        self.assertGreaterEqual(theorems, 8)
        wf = (ROOT / ".github/workflows/lean.yml").read_text(encoding="utf-8")
        self.assertIn("leanprover/lean-action@", wf)

    def test_github_workflows_sha_pinned_and_codeql_present(self):
        """Verify every GitHub Action in .github/workflows uses a 40-char commit SHA."""
        self.assertTrue((ROOT / ".github/workflows/codeql.yml").is_file())
        uses_re = re.compile(r"uses:\s+([^\s#]+)")
        sha_re = re.compile(r"^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+(?:/[A-Za-z0-9_./-]+)?@[0-9a-f]{40}$")
        for wf in sorted(glob.glob(str(ROOT / ".github/workflows/*.yml"))):
            body = Path(wf).read_text(encoding="utf-8")
            self.assertIn("permissions:", body, wf)
            for m in uses_re.finditer(body):
                self.assertRegex(m.group(1), sha_re, f"unpinned action {m.group(1)} in {wf}")

    def test_python_100_percent_docstring_coverage(self):
        """Verify every module, class, and public function in scripts/, tests/, and fuzz/ has a docstring."""
        missing = []
        for folder in ("scripts", "tests", "fuzz"):
            d = ROOT / folder
            if not d.is_dir():
                continue
            for p in sorted(d.glob("*.py")):
                rel = p.relative_to(ROOT).as_posix()
                tree = ast.parse(p.read_text(encoding="utf-8"), filename=rel)
                if not ast.get_docstring(tree):
                    missing.append(f"{rel}:<module>")
                for node in ast.walk(tree):
                    if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
                        if not node.name.startswith("_") and not ast.get_docstring(node):
                            missing.append(f"{rel}:{node.name}")
        self.assertEqual(missing, [], f"Missing Python docstrings: {missing}")


if __name__ == "__main__":
    unittest.main()
