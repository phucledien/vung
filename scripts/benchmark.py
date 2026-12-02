#!/usr/bin/env python3
"""Measure the release CLI's synthetic explorer/cache suite on macOS or Linux."""
import datetime
import json
import math
import os
from pathlib import Path
import platform
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
COUNTS = (10, 100, 1000)
PHASES = ("coldMilliseconds", "warmMilliseconds", "freshMilliseconds")
WARMUPS, SAMPLES = 2, 20


def output(*args):
    return subprocess.check_output(args, cwd=ROOT, text=True).strip()


def measure(binary):
    # wait4 returns resource usage for this child alone. The compiler and prior
    # benchmark processes would contaminate a cumulative RUSAGE_CHILDREN reading.
    with tempfile.TemporaryFile() as stdout:
        start = time.monotonic()
        with subprocess.Popen([binary, "benchmark"], cwd=ROOT, stdout=stdout) as process:
            _, status, usage = os.wait4(process.pid, 0)
            process.returncode = os.waitstatus_to_exitcode(status)
            if process.returncode:
                raise subprocess.CalledProcessError(process.returncode, process.args)
        wall_ms = (time.monotonic() - start) * 1000
        stdout.seek(0)
        cases = json.load(stdout)
    if [case["obligations"] for case in cases] != list(COUNTS):
        raise ValueError("Unexpected benchmark workloads")
    if any(not math.isfinite(case[k]) or case[k] < 0 for case in cases for k in PHASES):
        raise ValueError("Invalid benchmark timing")
    rss = usage.ru_maxrss * (1 if sys.platform == "darwin" else 1024)
    return {"cases": cases, "wallMs": wall_ms, "userCpuMs": usage.ru_utime * 1000,
            "systemCpuMs": usage.ru_stime * 1000, "peakResidentBytes": rss}


def percentile(values, percent):
    return sorted(values)[math.ceil(len(values) * percent / 100) - 1]


def main():
    if sys.platform != "darwin" and not sys.platform.startswith("linux"):
        raise SystemExit("This benchmark supports macOS and Linux.")
    swift_build = ["swift", "build", "-c", "release", "--package-path", "Tools"]
    started = time.monotonic()
    subprocess.run(swift_build, cwd=ROOT, stdout=sys.stderr, check=True)
    build_wall_ms = (time.monotonic() - started) * 1000
    binary = Path(output(*swift_build, "--show-bin-path")) / "vung"
    baseline = json.loads(output(binary, "check", "modal", "--law", "modal.valid-state"))
    if (baseline["status"], baseline["visitedStates"], baseline["checkedTransitions"]) != ("EXHAUSTIVE", 6, 18):
        raise ValueError("Expected the modal validity graph to close at 6 states and 18 edges")

    environment = {
        "revision": output("git", "rev-parse", "HEAD"),
        "dirty": bool(output("git", "status", "--porcelain")),
        "swift": output("swift", "--version"), "platform": platform.system(),
        "osVersion": platform.mac_ver()[0] or platform.release(), "kernel": platform.release(),
        "architecture": platform.machine(), "logicalCPUs": os.cpu_count(),
        "buildCommand": " ".join(swift_build), "buildWallMs": build_wall_ms,
    }
    if sys.platform == "darwin":
        environment.update(cpu=output("sysctl", "-n", "machdep.cpu.brand_string"),
                           physicalMemoryBytes=int(output("sysctl", "-n", "hw.memsize")))
    elif Path("/proc/meminfo").exists():
        mem_total = Path("/proc/meminfo").read_text().splitlines()[0].split()
        if mem_total[0] == "MemTotal:" and mem_total[2] == "kB":
            environment["physicalMemoryBytes"] = int(mem_total[1]) * 1024

    for _ in range(WARMUPS):
        measure(binary)
    samples = [measure(binary) for _ in range(SAMPLES)]
    summary = []
    for index, count in enumerate(COUNTS):
        row = {"obligations": count}
        for phase in PHASES:
            values = [sample["cases"][index][phase] for sample in samples]
            row[phase] = {f"p{p}": percentile(values, p) for p in (50, 95)}
        summary.append(row)
    print(json.dumps({
        "suite": "finite-modal-cache", "utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "environment": environment, "baseLaw": baseline["identity"], "warmups": WARMUPS,
        "sampleCount": SAMPLES, "percentileMethod": "nearest-rank", "summary": summary, "samples": samples,
    }, indent=2, allow_nan=False))


if __name__ == "__main__":
    main()
