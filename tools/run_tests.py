#!/usr/bin/env python3
"""Unified headless test runner for Forest Return (Godot 4.7+).

Discovers and runs all ``tests/test_*.gd`` SceneTree scripts via
``godot --headless --path <project> --script res://tests/<name>.gd``.

Examples:
    python tools/run_tests.py
    python tools/run_tests.py --filter aegis
    python tools/run_tests.py --jobs 6 --timeout 180
"""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
from dataclasses import dataclass
from pathlib import Path
import shutil
import subprocess
import sys
import time


@dataclass
class TestResult:
    name: str
    passed: bool
    returncode: int
    duration: float
    stdout: str
    stderr: str
    timed_out: bool = False


def find_godot(explicit: str | None) -> str:
    if explicit:
        return explicit
    for candidate in ("godot", "godot.exe", "godot4", "godot4.exe"):
        found = shutil.which(candidate)
        if found:
            return found
    raise FileNotFoundError(
        "Could not locate Godot executable in PATH. Pass --godot <path>."
    )


def run_single_test(
    godot_bin: str, project_dir: Path, test_file: Path, timeout: int
) -> TestResult:
    rel_res = f"res://tests/{test_file.name}"
    cmd = [
        godot_bin,
        "--headless",
        "--path",
        str(project_dir),
        "--script",
        rel_res,
    ]
    start = time.monotonic()
    try:
        proc = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=timeout,
        )
        duration = time.monotonic() - start
        passed = proc.returncode == 0
        return TestResult(
            name=test_file.name,
            passed=passed,
            returncode=proc.returncode,
            duration=duration,
            stdout=proc.stdout,
            stderr=proc.stderr,
        )
    except subprocess.TimeoutExpired as exc:
        duration = time.monotonic() - start
        stdout = exc.stdout if isinstance(exc.stdout, str) else ""
        stderr = exc.stderr if isinstance(exc.stderr, str) else ""
        return TestResult(
            name=test_file.name,
            passed=False,
            returncode=-1,
            duration=duration,
            stdout=stdout,
            stderr=stderr,
            timed_out=True,
        )


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Run Forest Return headless Godot SceneTree tests."
    )
    parser.add_argument(
        "--godot", default=None, help="Path to Godot executable (auto-detected if omitted)."
    )
    parser.add_argument(
        "--filter",
        default=None,
        help="Only run tests whose filename contains this substring (case-insensitive).",
    )
    parser.add_argument(
        "--jobs",
        type=int,
        default=4,
        help="Number of concurrent Godot headless processes (default: 4).",
    )
    parser.add_argument(
        "--timeout",
        type=int,
        default=180,
        help="Per-test timeout in seconds (default: 180).",
    )
    parser.add_argument(
        "--verbose",
        action="store_true",
        help="Print stdout/stderr for passing tests as well.",
    )
    args = parser.parse_args()

    project_dir = Path(__file__).resolve().parent.parent
    tests_dir = project_dir / "tests"
    if not tests_dir.is_dir():
        print(f"ERROR: tests directory not found at {tests_dir}", file=sys.stderr)
        return 2

    godot_bin = find_godot(args.godot)
    test_files = sorted(tests_dir.glob("test_*.gd"))
    if args.filter:
        needles = [n.strip().lower() for n in args.filter.split(",") if n.strip()]
        test_files = [
            p for p in test_files if any(n in p.name.lower() for n in needles)
        ]

    if not test_files:
        print("No matching test files found.")
        return 1

    print(
        f"Running {len(test_files)} test(s) with {args.jobs} worker(s) using {godot_bin}..."
    )
    suite_start = time.monotonic()
    results: list[TestResult] = []

    with ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
        future_map = {
            pool.submit(run_single_test, godot_bin, project_dir, tf, args.timeout): tf
            for tf in test_files
        }
        for fut in as_completed(future_map):
            res = fut.result()
            results.append(res)
            status = "TIMEOUT" if res.timed_out else ("PASS" if res.passed else "FAIL")
            print(f"[{status:7s}] {res.name} ({res.duration:.2f}s)", flush=True)
            if not res.passed or args.verbose:
                combined = (res.stdout + "\n" + res.stderr).strip()
                if combined:
                    tail = combined.splitlines()[-25:]
                    for line in tail:
                        print(f"    {line}")

    results.sort(key=lambda r: r.name)
    passed_count = sum(1 for r in results if r.passed)
    failed = [r for r in results if not r.passed]
    total_time = time.monotonic() - suite_start

    print("-" * 60)
    print(
        f"Summary: {passed_count}/{len(results)} passed, {len(failed)} failed in {total_time:.2f}s"
    )
    if failed:
        print("Failed tests:")
        for r in failed:
            reason = "TIMEOUT" if r.timed_out else f"exit={r.returncode}"
            print(f"  - {r.name} ({reason}, {r.duration:.2f}s)")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
