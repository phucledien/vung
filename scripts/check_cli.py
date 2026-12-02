#!/usr/bin/env python3
"""Exercise the real CLI, including non-success exits and backend honesty."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

parser = argparse.ArgumentParser()
parser.add_argument("--binary", type=Path)
parser.add_argument("--with-proofs", action="store_true")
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

def run(arguments, code, environment=None):
    result = subprocess.run(
        [str(binary), *arguments], text=True, capture_output=True,
        env={**os.environ, **(environment or {})}, timeout=180,
    )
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
    with TemporaryDirectory() as directory:
        unavailable = json.loads(run(
            ["check", "modal", "--backend", backend, "--artifact-dir", directory], 2,
            {"VUNG_" + backend.upper(): "/unavailable/vung-test-backend"},
        ).stdout)
    assert unavailable["status"] == "UNSUPPORTED"
    assert not unavailable["provenance"]["executed"]

for arguments in [["prove"], ["check", "unknown"], ["check", "modal", "--backend"],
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

checkout = json.loads(run(["check", "checkout", "--all"], 0).stdout)
assert len(checkout) == 5 and all(
    report["status"] == "EXHAUSTIVE" and report["visitedStates"] == 120 and report["checkedTransitions"] == 1560
    for report in checkout
)

with TemporaryDirectory() as directory:
    root = Path(directory)
    artifact = json.loads(run(["export", "checkout"], 0).stdout)
    correct = next(edge for edge in artifact["transitions"] if edge["action"] == "successSecond")
    artifact["transitions"].append({**correct, "action": "successFirst"})
    states = {canonical(state): index for index, state in enumerate(artifact["states"])}
    actions = {action: index for index, action in enumerate(artifact["actions"])}
    artifact["transitions"].sort(key=lambda edge: (states[canonical(edge["source"])], actions[edge["action"]]))
    candidate = root / "checkout.json"
    candidate.write_bytes(canonical(artifact))
    result = json.loads(run(
        ["check", "checkout", "--law", "checkout.stale-reply", "--model-file", str(candidate), "--replay-dir", directory], 1,
    ).stdout)
    assert result["counterexample"][-1] == "successFirst"
    assert result["violatingState"]["route"] == "complete"
    replay = json.loads(run(["replay", str(root / result["replayFile"])], 0).stdout)
    assert replay["status"] == "REFUTED" and replay["violatingState"] == result["violatingState"]

with TemporaryDirectory() as directory:
    options = ["--all", "--cache-dir", directory]
    first = json.loads(run(["check", "modal", "--changed", *options], 0).stdout)
    second = json.loads(run(["check", "--changed", "modal", *options], 0).stdout)
    assert all(law["cache"] == "miss" for law in first)
    assert all(law["cache"] == "hit" for law in second)
    audit = json.loads(run(["audit", "modal", *options], 0).stdout)
    assert all(law["cache"] == "confirmed" for law in audit)
    entry = next(Path(directory).glob("*.json"))
    entry.write_bytes(b"{}")
    repaired = json.loads(run(["check", "modal", "--changed", *options], 0).stdout)
    assert sum(law["cache"] == "miss" for law in repaired) == 1
    resized = json.loads(run(["check", "modal", "--changed", "--max-depth", "33", *options], 0).stdout)
    assert all(law["cache"] == "miss" for law in resized)

if args.with_proofs:
    with TemporaryDirectory() as directory:
        def validate_artifact(path, digest):
            assert hashlib.sha256(Path(path).read_bytes()).hexdigest() == digest

        for backend, trust in [("z3", "smt-solver-trusted"), ("lean", "lean-kernel")]:
            proof_options = ["--backend", backend, "--artifact-dir", directory]
            for suite, count in [("modal", 6), ("checkout", 5)]:
                checked = json.loads(run(["check", suite, "--all", *proof_options], 0).stdout)
                assert len(checked) == count and all(law["status"] == "PROVED" for law in checked)
                for law in checked:
                    evidence = law["provenance"]
                    assert evidence["trustBasis"] == trust and evidence["version"]
                    assert evidence["timeoutSeconds"] == 10
                    validate_artifact(evidence["artifact"], evidence["artifactHash"])
            primitives = json.loads(run(["prove", "primitives", *proof_options], 0).stdout)
            assert len(primitives) == 2
            assert all(law["status"] == "PROVED" and law["proof"]["result"]["trustBasis"] == trust for law in primitives)
            assert primitives[1]["dependencyHashes"] == [primitives[0]["proof"]["artifactHash"]]
            for law in primitives:
                validate_artifact(law["proof"]["artifact"], law["proof"]["artifactHash"])

print("CLI contract passed for both suites, bounds, canonical export, replay, and incremental audit.")
