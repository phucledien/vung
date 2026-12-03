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
parser.add_argument("--validate-schemas", action="store_true",
                    help="validate emitted --report documents with the jsonschema package")
args = parser.parse_args()
root = Path(__file__).resolve().parents[1]
schema_dir = root / "schemas"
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

def validate_schema(kind, document):
    if args.validate_schemas:
        from jsonschema import Draft202012Validator
        schema = json.loads((schema_dir / f"{kind}.schema.json").read_bytes())
        Draft202012Validator.check_schema(schema)
        Draft202012Validator(schema).validate(document)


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
    report_path = root / "reports" / "suite.json"
    transport = ["--report", str(report_path)]
    records = json.loads(run(["check", "modal", *transport], 0).stdout)
    document = json.loads(report_path.read_bytes())
    validate_schema("report", document)
    assert document["policyMet"] and not document["illustrative"]
    assert document["modelDigest"] == report["identity"]["modelHash"]
    assert [r["lawId"] for r in document["results"]] == sorted(law["law"] for law in records)
    assert all(r["status"] == "PROVEN" and r["evidence"] == "exhaustive" and
               r["scope"]["kind"] == "finite" and r["scope"]["complete"] and
               r["scope"]["reachableStates"] == 6 and r["scope"]["transitions"] == 18 and
               r["engine"] == "explorer" and "trace" not in r for r in document["results"])
    assert run(["check", "modal", "--law", report["law"], *transport], 2).stderr
    for budget, expected in [(["--max-depth", "0"], "BOUNDED"), (["--max-states", "1"], "UNKNOWN")]:
        run(["check", "modal", *budget, *transport], 2)
        incomplete = json.loads(report_path.read_bytes())
        validate_schema("report", incomplete)
        assert not incomplete["policyMet"]
        assert all(r["status"] == expected and r["evidence"] == "none" and
                   not r["scope"]["complete"] for r in incomplete["results"])
    run(["check", "modal", "--backend", "z3", "--artifact-dir", directory, *transport], 2,
        {"VUNG_Z3": "/unavailable/vung-test-backend"})
    unavailable = json.loads(report_path.read_bytes())
    validate_schema("report", unavailable)
    assert not unavailable["policyMet"] and all(r["status"] == "UNSUPPORTED" for r in unavailable["results"])
    # Exercise the solver's timeout translation without depending on machine speed.
    timeout_solver = root / "timeout-z3"
    timeout_solver.write_text('#!/bin/sh\nif [ "$1" = --version ]; then echo "Z3 version test-fixture"; '
                              'else echo unknown; echo \'(:reason-unknown "timeout")\'; fi\n')
    timeout_solver.chmod(0o700)
    run(["check", "modal", "--backend", "z3", "--artifact-dir", directory, *transport], 2,
        {"VUNG_Z3": str(timeout_solver)})
    timed_out = json.loads(report_path.read_bytes())
    validate_schema("report", timed_out)
    assert not timed_out["policyMet"] and all(r["status"] == "TIMEOUT" for r in timed_out["results"])
    assert timed_out["toolchain"]["z3"] == "Z3 version test-fixture"
    model_path.write_bytes(export)
    requested = ["check", "modal", "--model-file", str(model_path), "--replay-dir", str(root)]
    assert json.loads(run(requested, 0).stdout) == report

    edge = next(edge for edge in model["transitions"] if edge["source"] == "openingHalf" and edge["action"] == "dismiss")
    edge["target"] = "invalid"
    model_path.write_bytes(canonical(model))
    results = json.loads(run([*requested, "--all", *transport], 1).stdout)
    mutant = next(result for result in results if result["law"] == "modal.valid-state")
    assert mutant["status"] == "REFUTED" and mutant["counterexample"] == ["present", "tick", "dismiss"]
    assert mutant["identity"]["modelHash"] != report["identity"]["modelHash"]
    replay_path = root / mutant["replayFile"]
    replay = json.loads(replay_path.read_bytes())
    assert hashlib.sha256(canonical(replay["law"])).hexdigest() == mutant["identity"]["lawHash"]
    witness = json.loads(run(["replay", str(replay_path)], 0).stdout)
    assert witness["status"] == "REFUTED" and witness["violatingState"] == "invalid"
    assert witness["identity"] == mutant["identity"]

    document = json.loads(report_path.read_bytes())
    validate_schema("report", document)
    assert not document["policyMet"]
    failed = next(r for r in document["results"] if r["lawId"] == mutant["law"])
    assert failed["status"] == "FAILED" and failed["evidence"] == "counterexample"
    assert failed["lawDigest"] == mutant["identity"]["lawHash"]
    trace_path = report_path.parent / failed["trace"]
    trace = json.loads(trace_path.read_bytes())
    validate_schema("trace", trace)
    assert trace["initial"] == {"state": "hidden"}
    assert [step["event"] for step in trace["steps"]] == mutant["counterexample"]
    assert trace["minimality"] == "shortest-accepted-events"
    assert trace["steps"][-1]["after"]["state"] == "invalid"
    assert trace["modelDigest"] == document["modelDigest"] and trace["lawDigest"] == failed["lawDigest"]
    trace_path.write_text(json.dumps(trace, indent=2))
    successful_replay = json.loads(run(["replay", str(trace_path)], 0).stdout)
    assert successful_replay["status"] == "REFUTED" and successful_replay["violatingState"] == "invalid"
    for stale in [{**trace, "modelDigest": "a" * 64}, {**trace, "lawDigest": "b" * 64},
                  {**trace, "illustrative": True}, {**trace, "steps": trace["steps"][:-1]}]:
        trace_path.write_bytes(canonical(stale))
        assert run(["replay", str(trace_path)], 2).stderr
    for change in [{"before": {"state": "visible"}}, {"payload": {"unhandled": 1}},
                   {"outcome": "blocked"}, {"effects": ["forged"]}]:
        trace_path.write_bytes(canonical({**trace, "steps": [{**trace["steps"][0], **change}, *trace["steps"][1:]]}))
        assert run(["replay", str(trace_path)], 2).stderr
    longer_steps = [{"event": "dismiss", "before": trace["initial"], "after": trace["initial"],
                     "outcome": "accepted", "payload": {}}, *trace["steps"]]
    longer = {**trace, "steps": [{**step, "index": i} for i, step in enumerate(longer_steps)]}
    trace_path.write_bytes(canonical(longer))
    assert run(["replay", str(trace_path)], 2).stderr
    trace_path.write_bytes(canonical({**longer, "minimality": "not-established"}))
    assert json.loads(run(["replay", str(trace_path)], 0).stdout)["violatingState"] == "invalid"
    trace_path.write_bytes(canonical(trace))
    (trace_path.parent / (trace["modelDigest"] + ".model.json")).write_bytes(export)
    assert "identityMismatch" in run(["replay", str(trace_path)], 2).stderr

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

recovery = ["recover", "checkout"]
safe = json.loads(run(recovery, 0).stdout)
assert safe["law"] == "checkout.recover" and safe["status"] == "EXHAUSTIVE" and safe["reachableSources"] == 12
assert safe["graphClosed"] and safe["identity"]["modelHash"] == checkout[0]["identity"]["modelHash"]
cutoff = json.loads(run([*recovery, "--max-states", "2"], 2).stdout)
assert cutoff["status"] == "UNKNOWN" and not cutoff["graphClosed"]
with TemporaryDirectory() as directory:
    path = Path(directory) / "checkout.json"
    command = [*recovery, "--model-file", str(path)]
    candidate = json.loads(run(["export", "checkout"], 0).stdout)
    candidate["transitions"] = [e for e in candidate["transitions"] if e["source"]["route"] != "submitting"]
    path.write_bytes(canonical(candidate))
    trapped = json.loads(run(command, 1).stdout)
    assert trapped["status"] == "REFUTED" and trapped["counterexample"][-1] == "submit"
    assert trapped["violatingState"]["route"] == "submitting" and trapped["graphClosed"]
    candidate["transitions"] = []
    path.write_bytes(canonical(candidate))
    inactive = json.loads(run(command, 2).stdout)
    assert inactive["status"] == "UNKNOWN" and inactive["graphClosed"] and inactive["reachableSources"] == 0
    candidate["actions"].remove("submit")
    path.write_bytes(canonical(candidate))
    assert run(command, 2).stderr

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
    report_path = root / "exchange.json"
    run(["check", "checkout", "--model-file", str(candidate), "--report", str(report_path)], 1)
    document = json.loads(report_path.read_bytes())
    validate_schema("report", document)
    stale = next(r for r in document["results"] if r["lawId"] == result["law"])
    trace_path = root / stale["trace"]
    validate_schema("trace", json.loads(trace_path.read_bytes()))
    observed = json.loads(run(["replay", str(trace_path)], 0).stdout)
    assert observed["actions"] == result["counterexample"] and observed["violatingState"] == result["violatingState"]

with TemporaryDirectory() as directory:
    options = ["--all", "--cache-dir", directory]
    first = json.loads(run(["check", "modal", "--changed", *options], 0).stdout)
    report_path = Path(directory) / "suite.json"
    second = json.loads(run(["check", "--changed", "modal", *options, "--report", str(report_path)], 0).stdout)
    assert all(law["cache"] == "miss" for law in first)
    assert all(law["cache"] == "hit" for law in second)
    cached = json.loads(report_path.read_bytes())
    validate_schema("report", cached)
    assert cached["policyMet"] and all("Cache: hit." in r["message"] for r in cached["results"])
    audit = json.loads(run(["audit", "modal", *options], 0).stdout)
    assert all(law["cache"] == "confirmed" for law in audit)
    entry = next(p for p in Path(directory).glob("*.json") if p != report_path)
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
                path = Path(directory) / "suite.json"
                checked = json.loads(run(["check", suite, "--all", *proof_options, "--report", str(path)], 0).stdout)
                portable = json.loads(path.read_bytes())
                validate_schema("report", portable)
                expected = "smt-unsat" if backend == "z3" else "lean-kernel"
                assert portable["policyMet"] and len(portable["results"]) == count
                assert all(r["status"] == "PROVEN" and r["evidence"] == expected and
                           r["engine"] == backend and r["scope"]["complete"] for r in portable["results"])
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

# Guarded models: the model is a JSON document, so a bug is injected by editing it.
guarded = json.loads(run(["check", "checkout-guarded", "--all"], 0).stdout)
assert [law["law"] for law in guarded] == [
    "checkout.quantity", "checkout.active-request", "checkout.single-receipt",
    "checkout.nonempty-order", "checkout.stale-reply", "checkout.recover",
]
assert all(law["status"] == "EXHAUSTIVE" and law["semantics"] == "guarded-v1" and law["visitedStates"] == 120 and
           law["activations"] > 0 and law["acceptedTransitions"] + law["blockedEvents"] == 120 * 13 for law in guarded)
assert json.loads(run(["check", "checkout-guarded", "--max-states", "5"], 2).stdout)["status"] == "UNKNOWN"
assert json.loads(run(["check", "checkout-guarded", "--max-depth", "1"], 2).stdout)["status"] == "BOUNDED"
for backend in ["lean", "z3"]:
    assert json.loads(run(["check", "checkout-guarded", "--backend", backend], 2).stdout)["status"] == "UNSUPPORTED"
guarded_model = json.loads(run(["export", "checkout-guarded"], 0).stdout)
with TemporaryDirectory() as directory:
    folder = Path(directory)
    reply = next(rule for rule in guarded_model["transitions"] if rule["id"] == "reply-success")
    reply["guard"] = {"param": "succeeded"}
    (folder / "stale.json").write_bytes(canonical(guarded_model) + b"\n")
    options = ["--model-file", str(folder / "stale.json"), "--replay-dir", directory]
    refuted = json.loads(run(["check", "checkout-guarded", "--law", "checkout.stale-reply", *options], 1).stdout)
    assert refuted["status"] == "REFUTED" and refuted["counterexample"][-1]["id"] == "reply"
    replayed = json.loads(run(["replay", str(folder / refuted["replayFile"])], 0).stdout)
    assert replayed["status"] == "REFUTED" and replayed["events"] == refuted["counterexample"]
    witness = json.loads((folder / refuted["replayFile"]).read_bytes())
    witness["events"] = witness["events"][:-1]
    (folder / "short.json").write_bytes(canonical(witness) + b"\n")
    run(["replay", str(folder / "short.json")], 2)
    # The same check through files, for a model the tool does not know. Pretty-printed input is accepted.
    original = json.loads((folder / refuted["replayFile"]).read_bytes())
    (folder / "laws.json").write_text(json.dumps([original["law"]], indent=2))
    (folder / "pretty.json").write_text(json.dumps(guarded_model, indent=2))
    by_file = json.loads(run(["check-model", str(folder / "pretty.json"), str(folder / "laws.json"), "--all",
                              "--replay-dir", str(folder / "files")], 1).stdout)
    assert [law["status"] for law in by_file] == ["REFUTED"] and by_file[0]["identity"] == refuted["identity"]
    run(["replay", str(folder / "files" / by_file[0]["replayFile"]), "--laws", str(folder / "laws.json")], 0)
    (folder / "none.json").write_text("[]")
    run(["check-model", str(folder / "pretty.json"), str(folder / "none.json"), "--all"], 2)
    reply["guard"] = {"op": "pow", "args": []}
    (folder / "opcode.json").write_bytes(canonical(guarded_model) + b"\n")
    run(["check", "checkout-guarded", "--model-file", str(folder / "opcode.json")], 2)

print("CLI contract passed for both suites, bounds, canonical export, interchange reports, replay, and incremental audit.")
