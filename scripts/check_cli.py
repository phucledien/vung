#!/usr/bin/env python3
"""Exercise the real CLI, including non-success exits and backend honesty."""
import argparse
import json
from pathlib import Path
import subprocess

parser = argparse.ArgumentParser()
parser.add_argument("--binary", type=Path)
args = parser.parse_args()
root = Path(__file__).resolve().parents[1]
if args.binary:
    binary = args.binary.resolve()
else:
    subprocess.run(["swift", "build", "--package-path", str(root / "Tools")], check=True)
    directory = subprocess.check_output(
        ["swift", "build", "--package-path", str(root / "Tools"), "--show-bin-path"], text=True
    ).strip()
    binary = Path(directory) / "vung"

def run(arguments, code):
    result = subprocess.run([str(binary), *arguments], text=True, capture_output=True)
    assert result.returncode == code, (arguments, result.returncode, result.stdout, result.stderr)
    return result

report = json.loads(run(["check", "modal"], 0).stdout)
assert report["status"] == "EXHAUSTIVE"
assert report["law"] == "modal.valid-state"
assert report["visitedStates"] == 6 and report["checkedTransitions"] == 18
assert report["semantics"] == "finite-table-v0" and report["assumptions"]
assert json.loads(run(["check", "modal", "--backend", "explorer"], 0).stdout) == report
for backend in ["lean", "z3"]:
    unavailable = json.loads(run(["check", "modal", "--backend", backend], 2).stdout)
    assert unavailable["status"] == "UNSUPPORTED" and unavailable["visitedStates"] == 0
for arguments in [["prove"], ["check", "--changed"], ["check", "modal", "--backend"],
                  ["check", "modal", "--backend", "bogus"], ["check", "modal", "--all"]]:
    assert run(arguments, 2).stderr
assert "Usage:" in run(["--help"], 0).stdout
print("10 CLI cases passed: evidence counts, backend status, exit codes, syntax and help.")
