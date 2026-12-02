#!/usr/bin/env python3
"""Exercise the real CLI, including non-success exits and backend honesty."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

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

def canonical(value):
    return json.dumps(value, sort_keys=True, ensure_ascii=False, separators=(",", ":")).encode()


report = json.loads(run(["check", "modal"], 0).stdout)
assert report["status"] == "EXHAUSTIVE"
assert report["law"] == "modal.valid-state"
assert report["visitedStates"] == 6 and report["checkedTransitions"] == 18
assert report["semantics"] == "finite-projections-v1" and report["assumptions"]
assert json.loads(run(["check", "modal", "--backend", "explorer"], 0).stdout) == report
laws = json.loads(run(["check", "modal", "--all"], 0).stdout)
assert {result["law"] for result in laws} == {
    "modal.valid-state", "modal.route", "modal.containment", "modal.interaction", "modal.reversal", "modal.completion",
}
assert all(result["status"] == "EXHAUSTIVE" and result["provenance"]["executed"] for result in laws)
assert len({result["identity"]["lawHash"] for result in laws}) == len(laws)
assert json.loads(run(["check", "modal", "--law", "modal.reversal"], 0).stdout)["scope"] == "edge"
assert json.loads(run(["check", "modal", "--max-depth", "0"], 2).stdout)["status"] == "BOUNDED"
assert json.loads(run(["check", "modal", "--max-states", "1"], 2).stdout)["status"] == "UNKNOWN"
for backend in ["lean", "z3"]:
    unavailable = json.loads(run(["check", "modal", "--backend", backend], 2).stdout)
    assert unavailable["status"] == "UNSUPPORTED" and unavailable["visitedStates"] == 0
    assert not unavailable["provenance"]["executed"]

for arguments in [["prove"], ["check", "--changed"], ["check", "modal", "--backend"],
                  ["check", "modal", "--backend", "bogus"], ["check", "modal", "--law", "bogus"],
                  ["check", "modal", "--all", "--law", "modal.route"], ["check", "modal", "--max-depth", "-1"]]:
    assert run(arguments, 2).stderr
assert "Usage:" in run(["--help"], 0).stdout

export = run(["export", "modal"], 0).stdout.encode()
model = json.loads(export)
assert canonical(model) + b"\n" == export
assert hashlib.sha256(canonical(model)).hexdigest() == report["identity"]["modelHash"]
assert hashlib.sha256(canonical(report["assumptions"])).hexdigest() == report["identity"]["assumptionHash"]

with TemporaryDirectory() as directory:
    root = Path(directory)
    model_path = root / "modal.json"
    model_path.write_bytes(export)
    requested = ["check", "modal", "--model-file", str(model_path), "--replay-dir", str(root)]
    assert json.loads(run(requested, 0).stdout) == report

    edge = next(edge for edge in model["transitions"] if edge["source"] == "openingHalf" and edge["action"] == "dismiss")
    edge["target"] = "invalid"
    model_path.write_bytes(canonical(model))
    results = json.loads(run([*requested, "--all"], 1).stdout)
    mutant = next(result for result in results if result["law"] == "modal.valid-state")
    assert mutant["status"] == "REFUTED" and mutant["counterexample"] == ["present", "tick", "dismiss"]
    assert mutant["identity"]["modelHash"] != report["identity"]["modelHash"]
    replay_path = root / mutant["replayFile"]
    replay = json.loads(replay_path.read_bytes())
    assert hashlib.sha256(canonical(replay["law"])).hexdigest() == mutant["identity"]["lawHash"]
    witness = json.loads(run(["replay", str(replay_path)], 0).stdout)
    assert witness["status"] == "REFUTED" and witness["violatingState"] == "invalid"
    assert witness["identity"] == mutant["identity"]

    replay["actions"] = ["present"]
    replay_path.write_bytes(canonical(replay))
    assert run(["replay", str(replay_path)], 2).stderr
    replay["identity"]["modelHash"] = "0" * 64
    replay_path.write_bytes(canonical(replay))
    assert "identityMismatch" in run(["replay", str(replay_path)], 2).stderr

    model_path.write_bytes(b" " + canonical(model))
    assert run(requested, 2).stderr
    model["semantics"] = "unknown"
    model_path.write_bytes(canonical(model))
    assert "unsupportedSchema" in run(requested, 2).stderr

print("CLI contract passed for law suites, bounds, backend availability, canonical export and runtime replay.")
