# vung CLI

Check an example's independent laws, reproduce a counterexample, or inspect an external backend's evidence. Run the commands from the repository root with Swift 6. The explorer runs locally without an external proof tool.

## Check the guarded checkout

```sh
swift run --package-path Tools vung check checkout-guarded --all
swift run --package-path Tools vung check checkout-guarded --law checkout.stale-reply
swift run --package-path Tools vung check checkout-guarded --max-depth 1
swift run --package-path Tools vung export checkout-guarded > checkout.json
```

`checkout-guarded` is the `guarded-v1` suite. The default check selects its first law and `--all` selects all six. Each JSON report includes status, scope, semantics, the model, law and assumption digests, bounds, visited states, accepted transitions, blocked events and activations. The baseline reports `EXHAUSTIVE` with 120 states, 294 accepted transitions and 1,266 blocked events. The third command truncates the search and reports `BOUNDED` with exit 2. `--max-states N` sets the state budget; running out reports `UNKNOWN`. The defaults are depth 32 and 10,000 states.

To check a candidate, edit the exported JSON and pass it with `--model-file`. The file must keep the model ID and the canonical encoding: compact JSON with sorted keys. Add `--replay-dir DIR` to write `<law>.replay.json` for a refuted law, then run `vung replay DIR/<law>.replay.json`. Replay rechecks the digests, requires the law to be one the suite declares, and runs the events through `ModelRuntime`. [Walkthrough](../../../Examples/QuickStart/Sources/QuickStart/README.md) · [Format](../../../docs/IR.md)

This suite supports fresh explorer checks only. `--backend lean` and `--backend z3` report `UNSUPPORTED` with exit 2. `--changed`, `--report` and `vung audit checkout-guarded` are rejected with exit 2.

The sections below cover the legacy finite suites `modal` and `checkout`.

## Check any guarded model

`check-model` reads a model and an array of laws from JSON files, so it works on models that are not built into the tool. Encode a `ModelSpec` and a `[Law]` with `JSONEncoder` to produce them. The files do not need to be in canonical form.

```sh
swift run --package-path Tools vung check-model MODEL.json LAWS.json --all --replay-dir replays
swift run --package-path Tools vung replay replays/LAW_ID.replay.json --laws LAWS.json
```

It accepts `--all`, `--law`, `--max-depth`, `--max-states` and `--replay-dir`. Replay needs `--laws` so that a trace cannot bring its own requirement. [Complete example](../../../README.md#quick-start)

## Reading a result

| Status | Meaning | Exit code |
| --- | --- | --- |
| `EXHAUSTIVE` | Every reachable state was visited and the law held in all of them. | 0 |
| `REFUTED` | A sequence of events breaks the law. The report includes the shortest one. | 1 |
| `BOUNDED` | The depth limit stopped the search. Deeper states are unchecked. Raise `--max-depth`. | 2 |
| `UNKNOWN` | The state budget ran out, or nothing in the model exercises the law, so the result says nothing. | 2 |
| `UNSUPPORTED` | The chosen backend cannot check this. | 2 |

Three things in a report are easy to misread:

- **A result covers the model's declared bounds only.** The sign-in model allows at most three failures; the checkout allows three items and two payment attempts. Nothing is claimed beyond them.
- **A blocked event is normal.** If no rule accepts an event in the current state, nothing changes. The report counts these separately from accepted transitions.
- **A model that can break itself is refuted.** If a rule computes a value outside a field's declared range, or two rules accept the same event at once, the explorer reports it against whichever law you were checking.


[Full semantics](../../../docs/SEMANTICS.md)

## Check a legacy suite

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

For the legacy suites, a Lean or Z3 check reports `PROVED` when the backend accepts a closure certificate whose per-row law values were computed by the Swift explorer. It is not a proof of the law. `--changed` reuses matching complete finite explorer results. `audit` recomputes selected laws and compares available cached counts and statuses. `--fresh` bypasses the local evidence cache. For external backends use `--artifact-dir` to choose the generated-source directory. [Cache design](../../../docs/CACHING_AND_COMPOSITION.md) · [Lean setup](../VungLean/README.md) · [Z3 setup](../VungSMT/README.md)

## Benchmark

Run `swift run --package-path Tools vung benchmark` for the synthetic explorer benchmark. It repeats a small modal law with 10, 100 and 1,000 distinct obligation IDs, and times cold checking with writes, warm reads with integrity checks, and fresh checking. Timing begins after key construction. The recorded debug run was fastest when rechecking this small graph. [Debug timings and host](../../../docs/VALIDATION.md#synthetic-explorer-benchmark) · [Release measurements and commands](../../../benchmarks/README.md)

## What Lean and Z3 check today

`--backend lean` and `--backend z3` report `UNSUPPORTED` for guarded models.

On the legacy `modal` and `checkout` suites they run and print `PROVED`. Read that narrowly. The Swift explorer evaluates the law on every row of the table and writes a true or false flag per row. Lean or Z3 then confirms the listed rows are closed under the listed transitions and that every flag is true. The backend never sees the law or the model's rules, so this is not a proof of the law, and it adds little beyond `EXHAUSTIVE`.

`vung prove primitives --backend lean|z3` checks two standalone theorems about linear interpolation and rectangle containment. They are real results, but nothing connects them to a model yet. [Lean backend](../VungLean/README.md) · [Z3 backend](../VungSMT/README.md) · [Evidence policy](../../../docs/PROOF_POLICY.md)
