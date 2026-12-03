<p align="center">
  <img src="assets/hero.svg" alt="Vung. Don't just build it. Prove it." width="100%" />
</p>

# Vung

Vung (Vietnamese **vững**, “steadfast”) is an experimental Swift toolkit for checking interactive behavior. Define what a user can do in a typed model, write independent laws about what should happen, and execute the same model in your app. For example, a cancelled checkout request can finish after a retry. Vung checks whether that late reply can change the new order.

The runtime ships as independently selectable SwiftPM products. A separate development package explores the model and produces counterexamples you can replay. It can also run optional Lean and Z3 checks on the older finite-table suites. SwiftUI tests measure what the native view actually renders. [Architecture](ARCHITECTURE.md) · [Handover comparison](docs/HANDOVER.md)

![The same typed model feeds the development verifier and Swift runtime. Independent laws feed the verifier, and the runtime drives the native adapter.](assets/architecture.svg)

## Status

Vung is mid-migration and two semantics coexist.

| | Guarded IR (`guarded-v1`, the target) | Finite table (`finite-table-v0` / `finite-projections-v1`, legacy) |
| --- | --- | --- |
| Model | Typed fields, events with parameters, guarded rules, effects. All data. | A flat state × action table. The checkout table is enumerated from a hand-written Swift `switch`. |
| Checked today | The checkout: six laws, `EXHAUSTIVE` over 120 reachable states. | The modal (six laws) and the old checkout (five laws plus recovery). |
| Executed by an app | Not yet. | Yes. The Workbench app and the modal demo run this. |
| Lean and Z3 | `UNSUPPORTED`. No lowering exists. | A closure certificate check, described [below](#what-lean-and-z3-check-today). It is not a proof of the law. |
| Cache, `--report`, `audit` | Not yet. | Yes. |

So the model that is verified in the walkthrough below is not yet the model the apps execute. Moving the apps over and deleting the finite table are the next steps. [Implementation plan](PLAN.md) · [Semantics](docs/SEMANTICS.md)

## Quick start

From a checkout of this repository with Swift 6, check the guarded checkout model.

```sh
swift run --package-path Tools vung check checkout-guarded --all
```

The six checkout laws each report `EXHAUSTIVE` over 120 reachable states, 294 accepted transitions and 1,266 blocked events. [Checkout model and laws](Examples/Workbench/Model/README.md)

To use a product, add Vung to your package dependencies and select the libraries your target imports.

```swift
// Package dependencies
.package(url: "https://github.com/phucledien/vung.git", branch: "main")

// Target dependencies
.product(name: "VungIR", package: "vung"),
.product(name: "VungLaws", package: "vung"),
.product(name: "VungRuntime", package: "vung")
```

## From a law to a counterexample

### 1. Declare the requirement

A payment reply can arrive after its attempt was cancelled and a new one started. The requirement: only a reply to the live attempt may change the order. In the model, `reply` is one event with two parameters, the attempt `generation` and whether it `succeeded`. The law is a pre/post condition on every accepted `reply`. [Checkout specification](Examples/Workbench/SPEC.md) · [Model and laws](Examples/Workbench/Model/GuardedCheckout.swift)

```swift
.prePost("checkout.stale-reply", "Only a reply to the live attempt may change the order.", on: "reply",
         active && (.param("generation") .== generation)),
```

Here `active` and `generation` are `Expr.state("active")` and `Expr.state("generation")`, the values before the event. The law is an expression tree, not a Swift closure. It reads fields only and never refers to how a rule is written. The rules it constrains live in the same file as data.

```swift
Transition("reply-success", on: "reply",
           when: at("submitting") && active && (.param("generation") .== generation) && .param("succeeded"),
           set: ["active": false, "receipts": 1, "route": .tag("complete")]),
```

A reply whose guard is false is blocked: nothing changes and nothing is emitted. [VungIR](Sources/VungIR/README.md) · [VungLaws](Sources/VungLaws/README.md)

### 2. Check the model locally

```sh
swift run --package-path Tools vung check checkout-guarded --law checkout.stale-reply
```

The JSON output includes these fields.

```json
{
  "law": "checkout.stale-reply",
  "semantics": "guarded-v1",
  "status": "EXHAUSTIVE",
  "visitedStates": 120,
  "acceptedTransitions": 294,
  "blockedEvents": 1266,
  "activations": 24
}
```

The explorer tried all 13 admissible events in each of the 120 reachable states. 294 were accepted and 1,266 were blocked. A blocked event is not an edge. `activations` counts how often the law was exercised: 24 accepted replies. A law that nothing exercises reports `UNKNOWN`, not success. `EXHAUSTIVE` is a result about this bounded model (at most three items and two attempts), produced by the Swift explorer.

The other checkout laws use the same command with another law ID.

| Law ID | Scope | Requirement |
| --- | --- | --- |
| `checkout.quantity` | invariant | Quantity stays within the cart limit. |
| `checkout.active-request` | invariant | Only submission has a live request. |
| `checkout.single-receipt` | invariant | Completion records exactly one receipt. |
| `checkout.nonempty-order` | invariant | Delivery and payment require a nonempty cart. |
| `checkout.stale-reply` | pre/post | Only a reply to the live attempt may change the order. |
| `checkout.recover` | can reach | Every reachable pending payment has a path to retry or completion. |

### 3. Break the model and replay the counterexample

The model is a JSON document, so you inject a bug by editing it. Export the model, replace the guard of `reply-success` with one that forgets the live-attempt check, and write the file back in canonical form (sorted keys, no extra whitespace). The CLI rejects a model file that is not canonical.

```sh
swift run --package-path Tools vung export checkout-guarded > checkout.json
python3 - <<'EOF'
import json
model = json.load(open("checkout.json"))
rule = next(t for t in model["transitions"] if t["id"] == "reply-success")
rule["guard"] = {"op": "and", "args": [
    {"op": "eq", "args": [{"state": "route"}, {"lit": "submitting"}]},
    {"param": "succeeded"}]}
open("checkout.json", "w").write(json.dumps(model, sort_keys=True, separators=(",", ":"), ensure_ascii=False))
EOF
swift run --package-path Tools vung check checkout-guarded --law checkout.stale-reply \
  --model-file checkout.json --replay-dir replays
```

The check exits 1. The JSON output includes these fields.

```json
{
  "law": "checkout.stale-reply",
  "status": "REFUTED",
  "reason": "Accepted transition reply-success violates the law.",
  "replayFile": "checkout.stale-reply.replay.json"
}
```

The `counterexample` field holds the shortest trace: `add`, `openCart`, `forward`, `forward`, `submit`, then `reply` with generation 2 while attempt 1 is live. Replay it.

```sh
swift run --package-path Tools vung replay replays/checkout.stale-reply.replay.json
```

Replay recomputes the model and law digests, runs the events through `ModelRuntime`, and confirms the violation happens again. It exits 0 and reports `REFUTED` with method `runtime-replay`. The CLI contract script runs a similar edit on every CI run. [CLI guide](Tools/Sources/VungCLI/README.md) · [CLI contract script](scripts/check_cli.py)

### What Lean and Z3 check today

`--backend lean` and `--backend z3` on `checkout-guarded` report `UNSUPPORTED` and exit 2. No backend lowering exists for the guarded IR.

On the legacy `modal` and `checkout` suites the backends run, and the CLI prints status `PROVED` with trust basis `lean-kernel` or `smt-solver-trusted`. Read that status narrowly. The command needs Lean 4.19.0 on `PATH` or its path in `VUNG_LEAN`; without it the report is `UNSUPPORTED`.

```sh
swift run --package-path Tools vung check modal --law modal.interaction \
  --backend lean --artifact-dir .build/readme-proofs/lean
```

- The Swift explorer walks the finite graph and evaluates the law on every row. It writes a certificate: the reachable rows, their transitions, and a true or false flag per row.
- Lean or Z3 then checks that the listed rows are closed under the listed transitions and that every flag is true.
- The flags come from the Swift interpreter. The backend does not see the law's expression or the model's step function. It does not prove the law. It adds little beyond the explorer's `EXHAUSTIVE`.

`vung prove primitives --backend lean|z3` is different. It checks two standalone theorems, linear interpolation bounds and rectangle containment, that do not depend on a Swift truth table. They are also not connected to any model: nothing derives them from a model's motion or layout. The modal's `modal.containment` law checks three sampled positions in `Double` arithmetic.

Generating backend obligations from the model and the law is planned work. Lean and Z3 were not run for the 2026-12-03 validation; the last recorded backend run is in the validation record. [Lean backend](Tools/Sources/VungLean/README.md) · [Z3 backend](Tools/Sources/VungSMT/README.md) · [Evidence policy](docs/PROOF_POLICY.md) · [Validation record](docs/VALIDATION.md)

### Run the CI script

```sh
python3 scripts/check_cli.py
```

```text
CLI contract passed for both suites, bounds, canonical export, interchange reports, replay, and incremental audit.
```

The script checks the legacy suites and the guarded checkout: statuses, exit codes, bounds, export, mutation and replay. For the guarded checkout it injects a faulty `reply-success` guard and requires `REFUTED` and a successful replay. For the modal it injects a faulty transition and requires the replay `present → tick → dismiss`. With Lean 4.19.0, Z3 and Python's `jsonschema` installed, `--with-proofs --validate-schemas` also runs the certificate and primitive checks described above; the GitHub Actions `proofs` job does this. For `vung check`, exit `0` means the selected checks succeeded, `1` means a law was refuted, and `2` covers unsupported, inconclusive, or invalid runs. [CI workflow](.github/workflows/ci.yml) · [Evidence policy](docs/PROOF_POLICY.md)

## Package guides

| Product | Use it to |
| --- | --- |
| [VungCore](Sources/VungCore/README.md) | Legacy finite table: states, actions, transitions and typed projections. |
| [VungIR](Sources/VungIR/README.md) | Declare typed fields, parameterized events, guarded rules and effects as data. |
| [VungLaws](Sources/VungLaws/README.md) | State invariants, pre/post conditions and recovery over model fields. |
| [VungRuntime](Sources/VungRuntime/README.md) | Dispatch events through a state-owning runtime (`ModelRuntime`), or legacy actions through `Machine`. |
| [VungLogic](Sources/VungLogic/README.md) | Legacy laws over finite-table states, edges and fixed action sequences. |
| [VungFlow](Sources/VungFlow/README.md) | Represent a single active destination. |
| [VungLayout](Sources/VungLayout/README.md) | Check rectangle dimensions and containment. |
| [VungMotion](Sources/VungMotion/README.md) | Sample linear motion and retarget an interrupted segment. |
| [VungConcurrency](Sources/VungConcurrency/README.md) | Match asynchronous replies to the currently active request. |
| [VungDesign](Sources/VungDesign/README.md) | Use shared interaction sizes, spacing and color contrast calculations. |
| [VungSwiftUI](Sources/VungSwiftUI/README.md) | Bind a model to native controls on Apple platforms. |
| [Vung](Sources/Vung/README.md) | Adopt the umbrella product and interpolate a contained panel. |

Development tools have their own guides. [CLI](Tools/Sources/VungCLI/README.md) · [Explorer](Tools/Sources/VungExplorer/README.md) · [Evidence types](Tools/Sources/VungVerification/README.md) · [Lean](Tools/Sources/VungLean/README.md) · [Z3](Tools/Sources/VungSMT/README.md)

## Examples and evidence

| Example | Where to start |
| --- | --- |
| Modal | Present, interrupt and reverse a panel using manual ticks. Runs on the legacy finite table. [Model and pictures](Examples/Modal/Model/README.md) · [Native demo](Examples/Modal/App/Sources/VungModalDemo/README.md) |
| Workbench | Cancel a checkout, retry, then deliver the stale reply. The guarded model is checked; the iOS and macOS apps still execute the legacy table. The apps also include motion and control galleries. [Run the app](Examples/Workbench/README.md) · [Run the checkout model](Examples/Workbench/Model/README.md) |

An explorer result covers its declared states, events and bounds. `PROVED` identifies a solver or kernel result for the artifact it was given; for the finite suites that artifact is a closure certificate, not the law. A native observation is `TESTED` for the recorded platform and input. The package declares macOS 14 and iOS 17 deployment minimums. [Evidence policy](docs/PROOF_POLICY.md) · [Tested platforms](docs/VALIDATION.md)

[Implementation plan](PLAN.md) · [Semantics](docs/SEMANTICS.md) · [Contributor workflow](docs/AGENT_WORKFLOW.md) · [Benchmarks](benchmarks/README.md) · [MIT license](LICENSE)
