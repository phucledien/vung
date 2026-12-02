# vung CLI

Check an example's independent laws, reproduce a counterexample, or inspect an external backend's evidence. Run the commands from the repository root with Swift 6. The finite explorer runs locally without an external proof tool.

## Check a suite

```sh
swift run --package-path Tools vung check modal --all
swift run --package-path Tools vung check checkout --law checkout.stale-reply
swift run --package-path Tools vung check modal --all --max-depth 1
```

The default check selects the suite's first law. `--all` selects the six modal laws or five checkout state and edge laws. Each native JSON report includes status, scope, assumptions, model/law/assumption digests, bounds, visited states and checked transitions. The last command deliberately truncates the search. The native check command exits 0 for complete successful evidence, 1 for a refutation, and 2 for inconclusive results or invalid input. Use `vung --help` for the supported options.

For checkout recovery, run `swift run --package-path Tools vung recover checkout`. This checks whether every reachable pending state has some path to retry or completion. Use `--max-states N` to set its state budget. An incomplete search leaves recovery undecided.

## Export and replay

```sh
swift run --package-path Tools vung export modal > modal.json
swift run --package-path Tools vung check modal --all --model-file modal.json --replay-dir replays
```

The export is the baseline. A candidate with a faulty transition can be checked against the same laws. Preserve the canonical encoding and declared domains. A refuted candidate produces a replay file under `replays/`. For the invalid-state mutation, run `swift run --package-path Tools vung replay replays/modal.valid-state.replay.json`. Replay rechecks the evidence identity and runs the events through the runtime. The CLI regression script exercises this mutation end to end. [CLI checks](../../../scripts/check_cli.py) · [Canonical format](../../../docs/IR.md)

For interchange, write a full suite report with `swift run --package-path Tools vung check modal --all --report modal-report.json`. A refuted result links to its trace relative to the report. Pass that trace to `vung replay` and keep its companion model beside it. Read the wire status together with its evidence kind and scope. [Interchange schemas](../../../schemas/README.md)

## Evidence reuse and backends

```sh
swift run --package-path Tools vung check checkout --all --changed
swift run --package-path Tools vung audit checkout
swift run --package-path Tools vung prove primitives --backend z3
```

`--changed` reuses matching complete finite explorer results. `audit` recomputes selected laws and compares available cached counts and statuses. `--fresh` bypasses the local evidence cache. For external backends use `--artifact-dir` to choose the generated-source directory. [Cache design](../../../docs/CACHING_AND_COMPOSITION.md) · [Lean setup](../VungLean/README.md) · [Z3 setup](../VungSMT/README.md)

## Benchmark

Run `swift run --package-path Tools vung benchmark` for the synthetic explorer benchmark. It repeats a small modal law with 10, 100 and 1,000 distinct obligation IDs, and times cold checking with writes, warm reads with integrity checks, and fresh checking. Timing begins after key construction. The recorded debug run was fastest when rechecking this small graph. [Debug timings and host](../../../docs/VALIDATION.md#synthetic-explorer-benchmark) · [Release measurements and commands](../../../benchmarks/README.md)
