#!/usr/bin/env python3
"""
ADK Deterministic Test Auditor (test_auditor.py - stdlib-only)
Audits test files for silent "sorry" patterns and low-integrity tests:
  - TEST-01 (SKIPPED-OR-FOCUSED-TEST): .skip/.only/xit/@pytest.mark.skip/[Fact(Skip=...)]
  - TEST-02 (ESCAPE-HATCH): @ts-ignore, @ts-nocheck, # type: ignore, bare # noqa, eslint-disable, `: any`
  - TEST-03 (WEAK-OR-EMPTY-TEST): test block with zero assertions or only weak/tautological checks
  - TEST-04 (SWALLOWED-ERROR): empty catch {} or `except ...: pass` swallowing failures in tests
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import re
import sys
from typing import Any

sys.dont_write_bytecode = True

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")
if hasattr(sys.stderr, "reconfigure"):
    sys.stderr.reconfigure(encoding="utf-8")

CODE_EXTENSIONS = {".py", ".js", ".ts", ".tsx", ".jsx", ".cs", ".go", ".java"}
TS_EXTENSIONS = {".ts", ".tsx"}
JS_TS_EXTENSIONS = {".js", ".jsx", ".ts", ".tsx"}
IGNORE_DIRS = {
    ".git",
    "node_modules",
    "dist",
    "build",
    ".next",
    "venv",
    ".venv",
    "__pycache__",
    ".agents",
    ".codegraph",
}
TEST_NAME_PATTERN = re.compile(
    r"(?:\.(?:test|spec)\.[^.]+$|^test_.*\.py$|_test\.(?:py|go)$|Tests?\.(?:cs|java)$)",
    re.IGNORECASE,
)

SKIP_OR_FOCUS_RE = re.compile(
    r"\b(?:it|test|describe)\.(?:skip|only)\s*\("
    r"|\b(?:xit|xtest|xdescribe|fit|fdescribe)\s*\("
    r"|@pytest\.mark\.skip\b"
    r"|@unittest\.skip\b"
    r"|\bpytest\.skip\s*\("
    r"|\[(?:Fact|Theory)\s*\([^\]]*\bSkip\s*=",
)
DIRECTIVE_ESCAPE_RE = re.compile(
    r"@ts-ignore\b|@ts-nocheck\b|#\s*type:\s*ignore\b|#\s*noqa\b|\beslint-disable(?:-next-line)?\b"
)
TS_ANY_RE = re.compile(r":\s*any\b|\bas\s+any\b")
EMPTY_CATCH_INLINE_RE = re.compile(r"\bcatch\s*(?:\([^)]*\))?\s*\{\s*\}")
PY_EXCEPT_PASS_INLINE_RE = re.compile(r"^\s*except\b[^:]*:\s*(?:pass|\.\.\.)\s*(?:#.*)?$")
PY_EXCEPT_HEADER_RE = re.compile(r"^(\s*)except\b[^:]*:\s*(?:#.*)?$")

JS_TEST_START_RE = re.compile(r"^\s*(?:it|test)\s*\(")
PY_TEST_START_RE = re.compile(r"^(\s*)(?:async\s+)?def\s+(test_[A-Za-z0-9_]+)\s*\(")

ASSERTION_TOKEN_RE = re.compile(
    r"\b(?:expect|assert|Assert|should|verify)\b"
    r"|\.to(?:Be|Equal|StrictEqual|Match|Contain|Throw|HaveBeenCalled|Rejects|Resolves)"
    r"|\bpytest\.raises\b"
    r"|\bt\.(?:Error|Errorf|Fatal|Fatalf|Fail|FailNow)\b"
    r"|\bassert(?:Equals?|NotEqual|True|False|NotNull|Null|IsNone|IsNotNone|Throws|Raises|In|NotIn|Regex|Greater|Less|AlmostEqual)\b"
)
WEAK_ASSERTION_RE = re.compile(
    r"\.\s*(?:toBeDefined|toBeTruthy|toBeFalsy)\s*\(\s*\)"
    r"|\bexpect\s*\(\s*(?:true|false|1|0)\s*\)\s*\.\s*toBe\s*\(\s*(?:true|false|1|0)\s*\)"
    r"|\bassert\s+(?:True|not\s+None)\b"
    r"|\bassert\s+[A-Za-z0-9_.\[\]]+\s+is\s+not\s+None\b"
)


def is_test_file(path: Path) -> bool:
    return path.suffix.lower() in CODE_EXTENSIONS and bool(TEST_NAME_PATTERN.search(path.name))


def iter_test_files(targets: list[Path]) -> list[Path]:
    files: list[Path] = []
    self_path = Path(__file__).resolve()
    for target in targets:
        if not target.exists():
            continue
        if target.is_file():
            if target.resolve() != self_path and target.suffix.lower() in CODE_EXTENSIONS:
                files.append(target)
            continue
        for p in target.rglob("*"):
            if any(part in IGNORE_DIRS for part in p.parts):
                continue
            if p.is_file() and p.resolve() != self_path and is_test_file(p):
                files.append(p)
    return sorted(set(files))


def format_location(file_path: Path, base_dir: Path, line_no: int) -> str:
    try:
        rel_path = file_path.resolve().relative_to(base_dir.resolve()).as_posix()
    except ValueError:
        rel_path = file_path.as_posix()
    return f"{rel_path}:{line_no}"


def strip_comment(line: str, suffix: str) -> str:
    """Return code portion before single-line comment marker outside obvious URLs."""
    if suffix == ".py":
        return line.split("#", 1)[0]
    idx = line.find("//")
    if idx != -1 and (idx == 0 or line[idx - 1] != ":"):
        return line[:idx]
    return line


def make_finding(
    rule_id: str,
    category: str,
    severity: str,
    location: str,
    snippet: str,
    remediation: str,
) -> dict[str, Any]:
    return {
        "rule_id": rule_id,
        "category": category,
        "severity": severity,
        "location": location,
        "snippet": snippet.strip()[:140],
        "remediation": remediation,
    }


def scan_line_rules(
    lines: list[str],
    file_path: Path,
    base_dir: Path,
) -> list[dict[str, Any]]:
    findings: list[dict[str, Any]] = []
    suffix = file_path.suffix.lower()

    for idx, line in enumerate(lines, start=1):
        loc = format_location(file_path, base_dir, idx)
        if DIRECTIVE_ESCAPE_RE.search(line):
            findings.append(
                make_finding(
                    "TEST-02",
                    "ESCAPE-HATCH",
                    "HIGH",
                    loc,
                    line,
                    "Remove type/lint suppression in test; fix the underlying type or behavior.",
                )
            )

        code_part = strip_comment(line, suffix).strip()
        if not code_part or code_part.startswith(("/*", "*")):
            continue

        if SKIP_OR_FOCUS_RE.search(code_part):
            findings.append(
                make_finding(
                    "TEST-01",
                    "SKIPPED-OR-FOCUSED-TEST",
                    "HIGH",
                    loc,
                    code_part,
                    "Remove `.skip`/`.only` or declare unverified scope explicitly instead of skipping silently.",
                )
            )

        if suffix in TS_EXTENSIONS and TS_ANY_RE.search(code_part):
            findings.append(
                make_finding(
                    "TEST-02",
                    "ESCAPE-HATCH",
                    "HIGH",
                    loc,
                    code_part,
                    "Replace `any` in test with concrete types or `unknown`.",
                )
            )

        if EMPTY_CATCH_INLINE_RE.search(code_part) or PY_EXCEPT_PASS_INLINE_RE.search(line):
            findings.append(
                make_finding(
                    "TEST-04",
                    "SWALLOWED-ERROR",
                    "HIGH",
                    loc,
                    line,
                    "Do not swallow exceptions in tests; assert the expected error explicitly.",
                )
            )
        elif suffix == ".py":
            m = PY_EXCEPT_HEADER_RE.match(line)
            if m and idx < len(lines):
                next_line = lines[idx]
                if re.match(r"^\s*(?:pass|\.\.\.)\s*(?:#.*)?$", next_line):
                    findings.append(
                        make_finding(
                            "TEST-04",
                            "SWALLOWED-ERROR",
                            "HIGH",
                            loc,
                            f"{line.strip()} {next_line.strip()}",
                            "Do not swallow exceptions in tests; assert the expected error explicitly.",
                        )
                    )
    return findings


def evaluate_block_assertions(
    block_lines: list[str],
    start_line: int,
    header: str,
    file_path: Path,
    base_dir: Path,
) -> dict[str, Any] | None:
    suffix = file_path.suffix.lower()
    code_lines = [strip_comment(line, suffix) for line in block_lines]
    body_text = "\n".join(code_lines)

    strong_count = 0
    weak_count = 0
    for line in code_lines:
        if not line.strip():
            continue
        has_assert = bool(ASSERTION_TOKEN_RE.search(line))
        if not has_assert:
            continue
        if WEAK_ASSERTION_RE.search(line):
            weak_count += 1
        else:
            strong_count += 1

    loc = format_location(file_path, base_dir, start_line)
    if strong_count == 0 and weak_count == 0:
        if "TODO" in body_text or "FIXME" in body_text or len(block_lines) >= 1:
            return make_finding(
                "TEST-03",
                "WEAK-OR-EMPTY-TEST",
                "HIGH",
                loc,
                header,
                "Test block has no assertions; assert concrete return values, state, or errors.",
            )
    elif strong_count == 0 and weak_count > 0:
        return make_finding(
            "TEST-03",
            "WEAK-OR-EMPTY-TEST",
            "HIGH",
            loc,
            header,
            "Test relies only on weak/tautological assertions (`toBeDefined`/`toBeTruthy`/`assert True`); assert concrete behavior or invariants.",
        )
    return None


def scan_python_blocks(
    lines: list[str],
    file_path: Path,
    base_dir: Path,
) -> list[dict[str, Any]]:
    findings: list[dict[str, Any]] = []
    i = 0
    while i < len(lines):
        m = PY_TEST_START_RE.match(lines[i])
        if not m:
            i += 1
            continue
        base_indent = len(m.group(1))
        start_line = i + 1
        header = lines[i].strip()
        j = i + 1
        while j < len(lines):
            cur = lines[j]
            stripped = cur.strip()
            if stripped and not stripped.startswith("#"):
                indent = len(cur) - len(cur.lstrip(" "))
                if indent <= base_indent:
                    break
            j += 1
        finding = evaluate_block_assertions(lines[i + 1 : j], start_line, header, file_path, base_dir)
        if finding:
            findings.append(finding)
        i = j
    return findings


def scan_js_blocks(
    lines: list[str],
    file_path: Path,
    base_dir: Path,
) -> list[dict[str, Any]]:
    findings: list[dict[str, Any]] = []
    i = 0
    while i < len(lines):
        if not JS_TEST_START_RE.match(lines[i]):
            i += 1
            continue
        start_line = i + 1
        header = lines[i].strip()
        if SKIP_OR_FOCUS_RE.search(header):
            i += 1
            continue

        paren_depth = 0
        saw_open_paren = False
        j = i
        while j < len(lines):
            code = strip_comment(lines[j], file_path.suffix.lower())
            for ch in code:
                if ch == "(":
                    paren_depth += 1
                    saw_open_paren = True
                elif ch == ")":
                    paren_depth -= 1
            j += 1
            if saw_open_paren and paren_depth <= 0:
                break

        finding = evaluate_block_assertions(lines[i:j], start_line, header, file_path, base_dir)
        if finding:
            findings.append(finding)
        i = j
    return findings


def scan_file(file_path: Path, base_dir: Path) -> list[dict[str, Any]]:
    try:
        text = file_path.read_text(encoding="utf-8", errors="replace")
    except Exception:
        return []

    lines = text.splitlines()
    findings = scan_line_rules(lines, file_path, base_dir)
    suffix = file_path.suffix.lower()
    if suffix == ".py":
        findings.extend(scan_python_blocks(lines, file_path, base_dir))
    elif suffix in JS_TS_EXTENSIONS:
        findings.extend(scan_js_blocks(lines, file_path, base_dir))
    return findings


def main() -> None:
    parser = argparse.ArgumentParser(description="ADK Deterministic Test Auditor (Anti-Silent-Sorry & Weak-Assertion Check)")
    parser.add_argument("paths", nargs="*", default=["."], help="Test files or directories to scan")
    parser.add_argument("--json", action="store_true", help="Output structured JSON report")
    args = parser.parse_args()

    base_dir = Path.cwd()
    target_paths = [Path(p) for p in args.paths]
    test_files = iter_test_files(target_paths)

    all_findings: list[dict[str, Any]] = []
    for f in test_files:
        all_findings.extend(scan_file(f, base_dir))

    high_count = sum(1 for x in all_findings if x["severity"] in ("CRITICAL", "HIGH"))
    verdict = "PASS" if not all_findings else ("FAIL" if high_count > 0 else "CONDITIONAL_PASS")

    report = {
        "scanner": "test_auditor",
        "files_scanned": len(test_files),
        "total_findings": len(all_findings),
        "high_count": high_count,
        "verdict": verdict,
        "findings": all_findings,
    }

    if args.json:
        print(json.dumps(report, indent=2, ensure_ascii=False))
    else:
        print(
            f"=== [TEST INTEGRITY AUDITOR] verdict: {verdict} "
            f"(Scanned: {len(test_files)} test files, Findings: {len(all_findings)}) ==="
        )
        if all_findings:
            print("| Rule | Category | Severity | Location | Remediation |")
            print("|---|---|---|---|---|")
            for item in all_findings:
                print(
                    f"| `{item['rule_id']}` | `{item['category']}` | {item['severity']} "
                    f"| `{item['location']}` | {item['remediation']} |"
                )
        else:
            print("No skipped tests, escape hatches, empty/weak-only tests, or swallowed errors detected.")

    sys.exit(1 if verdict == "FAIL" else 0)


if __name__ == "__main__":
    main()
