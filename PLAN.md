# Plan

What is built, what is not, and the order of work. [Validation record](docs/VALIDATION.md) · [Architecture](ARCHITECTURE.md) · [Semantics](docs/SEMANTICS.md)

## Where the repository stands

Two model formats coexist while the code migrates.

- **`guarded-v1` is the target.** A model is data: typed state fields, events with typed parameters, guarded rules, simultaneous updates and typed effects. Laws are data over those fields. The checkout and the quick start use it. [VungIR](Sources/VungIR/README.md) · [VungLaws](Sources/VungLaws/README.md) · [Guarded checkout](Examples/Workbench/Model/GuardedCheckout.swift)
- **The finite table is legacy, pending removal.** It is a flat state × action table with no fields, guards, event parameters or effects. The Workbench app, the modal, the cache, the `--report` format and both proof backends still run on it.

Things to keep in mind until the migration is done:

1. The legacy checkout is not written as a model. A Swift `switch` in [Checkout.swift](Examples/Workbench/Model/Checkout.swift) is enumerated into the table, and its laws in [CheckoutLaws.swift](Examples/Workbench/Model/CheckoutLaws.swift) are Swift closures turned into state sets.
2. Lean and Z3 report `PROVED` for the legacy suites, but they check a certificate whose per-row law values are computed in Swift ([Certificates.swift](Tools/Sources/VungExplorer/Certificates.swift)). That is not a proof of the law.
3. The two standalone theorems (linear bounds, rectangle containment) are real Lean and Z3 results, but nothing derives them from a model. The modal's containment law checks three `Double` samples.
4. The guarded checkout is checked, but no app executes it yet. The modal is not ported, because `guarded-v1` has no fixed-point values for geometry.

## Status by area

"Done" means built and tested with a failing mutation. "Partial" means code exists and something listed is open. "Open" means not built.

| Area | Status | What exists | What remains |
| --- | --- | --- | --- |
| Packages and CI | Partial | Root and Tools packages, macOS, Linux and proof jobs, a check that no production target reaches a tool. [Workflow](.github/workflows/ci.yml) · [Structure check](scripts/check_structure.py) | Swift versions are not pinned to a patch release. |
| Model format | Partial | `ModelSpec`, expression tree, canonical JSON, type checks. [Model](Sources/VungIR/Model.swift) · [Tests](Tests/VungTests/GuardedModelTests.swift) | No JSON schema or golden file. Sorts are bool, bounded int and enum only. No source locations. |
| Transition semantics | Done for `guarded-v1` | `Model.dispatch` returns accepted, blocked, invalid event or trap. [Semantics](docs/SEMANTICS.md) | The legacy `FiniteModel.step` still exists beside it. |
| Laws | Partial | Invariant, pre/post and can-reach laws with stable IDs. A law nothing exercises reports `UNKNOWN`. [Law](Sources/VungLaws/Law.swift) | No protected manifest or approval record. Assumptions are labels that nothing evaluates. |
| Explorer | Partial | Breadth-first search, shortest trace, depth and state budgets. A reachable trap refutes. [Explorer](Tools/Sources/VungExplorer/ModelExplorer.swift) · [Tests](Tools/Tests/VungToolsTests/GuardedCheckoutTests.swift) | Deadlock and terminal states are not distinguished. |
| CLI and replay | Partial | `vung check-model`, `check`/`export checkout-guarded`, `replay`, exit codes 0, 1 and 2. [CLI](Tools/Sources/VungCLI/README.md) · [Contract script](scripts/check_cli.py) | Not installable on its own. `--report`, `--changed`, the cache and `audit` work only on the legacy suites. No spec-diff gate. |
| Checkout example | Partial | Guarded checkout with stale reply, cancellation and retry. Six injected bugs are each refuted by their own law, and every transition matches the legacy table. [Guarded checkout](Examples/Workbench/Model/GuardedCheckout.swift) | The app still runs the legacy table. |
| Effects | Partial | Typed effect declarations; rules return effect requests with the committed step. | No effect driver or scheduler. No law reads emitted effects. |
| Layout | Partial | Rectangle containment in Swift. [Layout](Sources/VungLayout/README.md) | Not part of a model. No ranges of screen sizes, no hit-target rules. |
| Motion | Partial | Retargeting from the current sample and exact linear samples in Swift. [Motion](Sources/VungMotion/README.md) | Not part of a model. No clock, duration or interruption in the model; no continuous-path check. |
| Flow | Partial | `canReach` laws, which are existential. | Fairness and any claim that progress will happen. |
| Lean and Z3 | Partial | Pinned Lean, an axiom audit, certificate checks on the legacy suites, two standalone theorems. [Lean](Tools/Sources/VungLean/README.md) · [Z3](Tools/Sources/VungSMT/README.md) | Obligations generated from a model and a law. Nothing exists for `guarded-v1`. |
| Cache | Partial | Content-addressed explorer cache with corruption checks, legacy suites only. [Cache design](docs/CACHING_AND_COMPOSITION.md) | Guarded models, change detection against a base revision. |
| Native apps | Partial | Workbench on iOS and macOS with UI tests; AppKit geometry test for the modal. [Native conformance](docs/NATIVE_CONFORMANCE.md) | They execute the legacy table. No measured geometry across environments, no injected clock. |
| Server example | Open | None. | A service with idempotency, a real database and concurrency tests. |
| Benchmarks | Partial | A synthetic cache benchmark over the legacy explorer. [Benchmark](benchmarks/README.md) | Any workload for guarded models. |

## Next, in order

1. **Run the app on the guarded checkout.** Move the Workbench app and its tests onto `GuardedCheckout` through `ModelRuntime`, with an effect driver for `requestPayment` and `cancelPayment`. Then delete `Checkout.swift`, `CheckoutLaws.swift` and the legacy `checkout` suite.
2. **Port the modal.** Add derived fields with checked fixed-point integers to `guarded-v1` so that progress and panel geometry are part of the model. Then delete `FiniteModel`, `FiniteLaw`, `FiniteProjections`, the `--report` format and its schemas.
3. **Move the cache and `audit` onto guarded models.**
4. **Real backend lowering.** Generate SMT and Lean obligations from `ModelSpec` and `Law`, not from a truth table computed in Swift. Until then the certificate results must not be presented as proofs of a law.
5. **Protected law manifest and a spec-diff check.**
6. **Then** continuous motion, fairness, and the macOS workspace and server examples.

Every step ships with a mutation that fails, or a written reason why none applies.

## Open decisions

These need the owner. Nothing here is decided.

- **VungDesign.** Design tokens and sRGB contrast are outside the verification scope. The module is a candidate for removal or for moving into the Workbench example.
- **The restated `checkout.stale-reply`.** The guarded requirement reads "Only a reply to the live attempt may change the order." The legacy text was "A stale reply leaves the order unchanged." The new law is at least as strong, but it is a specification change and awaits review under the [specification policy](docs/SPEC_POLICY.md).
- **The status word for certificate checks.** The CLI prints `PROVED` for a Lean or Z3 certificate check on the legacy suites. Renaming it belongs with step 4.
- **Numeric representation for geometry.** The fixed-point scale, rounding rule and overflow policy for step 2.
- **Order.** Whether layout and motion (step 2) should come before the app port (step 1).
- Stable public DSL shape, richer effect and scheduling semantics, and the release support matrix.
