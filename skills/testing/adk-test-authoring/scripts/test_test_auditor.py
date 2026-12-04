#!/usr/bin/env python3
"""Tests for ADK Deterministic Test Auditor (`test_auditor.py`)."""

from __future__ import annotations

import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

sys.dont_write_bytecode = True

SCRIPT_PATH = Path(__file__).resolve().parent / "test_auditor.py"


def run_auditor(target: Path) -> tuple[int, dict]:
    proc = subprocess.run(
        [sys.executable, "-B", str(SCRIPT_PATH), str(target), "--json"],
        capture_output=True,
        text=True,
        check=False,
    )
    payload = json.loads(proc.stdout)
    return proc.returncode, payload


class TestAuditorBehavior(unittest.TestCase):
    def test_detects_skip_escape_weak_assertion_and_swallowed_error_in_ts(self) -> None:
        skip_call = "it." + "skip"
        ts_ignore = "@ts-" + "ignore"
        weak_call = "toBe" + "Defined()"
        empty_catch = "catch (err) " + "{}"
        ts_content = "\n".join(
            [
                f"{skip_call}('skipped race condition test', () => {{",
                "  expect(1).toBe(1);",
                "});",
                "",
                "test('weak only test', () => {",
                f"  // {ts_ignore}",
                "  const result: any = calcDiscount(100);",
                f"  expect(result).{weak_call};",
                "});",
                "",
                "test('empty test with swallowed error', () => {",
                f"  try {{ doWork(); }} {empty_catch}",
                "});",
            ]
        )
        with tempfile.TemporaryDirectory() as tmp:
            sample = Path(tmp) / "wallet.test.ts"
            sample.write_text(ts_content, encoding="utf-8")

            code, report = run_auditor(sample)

        self.assertEqual(code, 1)
        self.assertEqual(report["verdict"], "FAIL")
        rule_ids = {f["rule_id"] for f in report["findings"]}
        self.assertEqual(rule_ids, {"TEST-01", "TEST-02", "TEST-03", "TEST-04"})

    def test_detects_python_skip_and_tautological_test(self) -> None:
        skip_dec = "@pytest.mark." + "skip(reason='later')"
        py_content = "\n".join(
            [
                "import pytest",
                "",
                skip_dec,
                "def test_skipped():",
                "    assert 1 == 1",
                "",
                "def test_tautology():",
                "    val = compute()",
                "    assert val is not None",
                "",
                "def test_swallowed():",
                "    try:",
                "        run_risky()",
                "    " + "except Exception:",
                "        pass",
            ]
        )
        with tempfile.TemporaryDirectory() as tmp:
            sample = Path(tmp) / "test_wallet.py"
            sample.write_text(py_content, encoding="utf-8")

            code, report = run_auditor(sample)

        self.assertEqual(code, 1)
        categories = {f["category"] for f in report["findings"]}
        self.assertIn("SKIPPED-OR-FOCUSED-TEST", categories)
        self.assertIn("WEAK-OR-EMPTY-TEST", categories)
        self.assertIn("SWALLOWED-ERROR", categories)

    def test_allows_strong_assertions_even_when_paired_with_toBeDefined(self) -> None:
        ts_content = "\n".join(
            [
                "test('prevents negative balance on concurrent withdraw', async () => {",
                "  const res = await withdrawPair(100, 70, 70);",
                "  expect(res).toBeDefined();",
                "  expect(res.finalBalance).toBeGreaterThanOrEqual(0);",
                "  expect(res.rejectedCount).toBe(1);",
                "});",
            ]
        )
        py_content = "\n".join(
            [
                "def test_split_preserves_total():",
                "    parts = split_amount(100, 3)",
                "    assert parts is not None",
                "    assert sum(parts) == 100",
                "    assert max(parts) - min(parts) <= 1",
            ]
        )
        with tempfile.TemporaryDirectory() as tmp:
            tmp_dir = Path(tmp)
            (tmp_dir / "wallet.test.ts").write_text(ts_content, encoding="utf-8")
            (tmp_dir / "test_split.py").write_text(py_content, encoding="utf-8")

            code, report = run_auditor(tmp_dir)

        self.assertEqual(code, 0)
        self.assertEqual(report["verdict"], "PASS")
        self.assertEqual(report["total_findings"], 0)


if __name__ == "__main__":
    unittest.main()
