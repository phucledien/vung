# Evidence interchange

Two JSON Schema draft 2020-12 documents describe a portable form of the legacy
finite-suite results and event traces. They go away with the finite table. [Report schema](report.schema.json) ·
[Trace schema](trace.schema.json)

## Write a suite report

```sh
swift run --package-path Tools vung check checkout --report evidence/checkout.json
```

The report covers every law registered with the suite's finite state, edge and
fixed-path checker. The separate checkout recovery command has its own result.
`--report` selects the whole ledger and rejects `--law`. The file is replaced
atomically after the run, including when a required law fails or remains
inconclusive. An argument, model validation or I/O error can leave a previous
file in place. Consumers should check the process result and the expected model
digest for each run. A completed check also emits Vung's native JSON to stdout.
[CLI exit policy](../docs/PROOF_POLICY.md)

Read the result's status **together with its evidence and scope**. This format
uses `PROVEN` for several evidence kinds.

| Native status | v0.1 status | Evidence and scope |
| --- | --- | --- |
| EXHAUSTIVE | PROVEN | `exhaustive`, complete finite closure under the declared assumptions |
| PROVED | PROVEN | `smt-unsat` or `lean-kernel` on the finite certificate, with backend version and trust basis |
| REFUTED | FAILED | `counterexample`, linked runtime-replayable trace |
| BOUNDED | BOUNDED | Depth cutoff, incomplete scope |
| UNKNOWN, ERROR, NOT_RUN | UNKNOWN | Inconclusive, with the native status and reason in the message |
| TIMEOUT, UNSUPPORTED | TIMEOUT, UNSUPPORTED | No successful evidence |

`policyMet` requires a qualifying result for every registered finite law. Each
result identifies the actual engine used, the predicate scope, the measured
elapsed milliseconds for this invocation, the declared domain sizes, budgets
and counts visited before termination. Cached results include the cache
disposition. Each assumption carries its text and the SHA-256 of its UTF-8
bytes. Solver rows include the SHA-256 of the input encoding when available.
The native report names the on-disk encoding. Finite closure, solver and kernel
evidence keep their distinct trust bases. Native observations belong to separate
test records.

## Replay a trace

For a refutation, resolve `results[].trace` relative to the report file and pass
that path to the CLI. This example uses `jq` to select the first failure.

```sh
trace=$(jq -er 'first(.results[] | select(.status == "FAILED") | .trace)' evidence/checkout.json)
swift run --package-path Tools vung replay "evidence/$trace"
```

Copy the adjacent `<model-digest>.model.json` with the trace. Replay validates
the candidate's canonical model digest and suite domain, resolves the law and
checks its digest, runs every event through the runtime, compares the recorded
steps, then confirms the violation. A shortest-event claim also undergoes a
fresh BFS length check.

The supported finite table records a state snapshot as `{"state": ...}`. Each
declared event takes one atomic step, including a stutter, with an empty
payload and `accepted` outcome. This IR has no clock or effect output. The
reader rejects illustrative traces and unsupported event, payload, effect or
time data. The report and trace schemas describe evidence transport. Canonical
model input uses [Vung's versioned finite IR](../docs/IR.md).

To validate generated documents against both schemas, install Python
`jsonschema==4.25.1` and run the CLI integration checks.

```sh
python3 scripts/check_cli.py --validate-schemas
```
