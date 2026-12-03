# Implementation plan

The plan of record is the design handover v0.1: tickets V-001 to V-018 and milestones M0 to M3. This file tracks those tickets against the code. [Original tickets and acceptance criteria](docs/handover/PLAN-v0.1.md) · [Ticket-by-ticket comparison](docs/HANDOVER.md) · [Validation record](docs/VALIDATION.md)

An earlier version of this file grouped work into "Stage 0–5". Those stages were not part of the handover and are retired.

## Where the repository stands

Two semantics coexist while the code migrates.

- **`guarded-v1` is the target.** A model is data: typed state fields, events with typed parameters, guarded rules, simultaneous updates and typed effects. Laws are data over those fields. It arrived on the branch `feat/guarded-ir`. The checkout is ported to it and its six laws close 120 reachable states. [VungIR](Sources/VungIR/README.md) · [VungLaws](Sources/VungLaws/README.md) · [Guarded checkout](Examples/Workbench/Model/GuardedCheckout.swift)
- **`finite-table-v0` / `finite-projections-v1` is legacy, pending removal.** It is a flat state × action table with no fields, guards, event parameters or effects. The Workbench app, the modal, the cache, the interchange reports and both proof backends still run on it.

Known gaps that the earlier documents understated:

1. The legacy checkout is not expressed in IR. A hand-written Swift `switch` (`destination(from:for:)` in [Checkout.swift](Examples/Workbench/Model/Checkout.swift)) is enumerated into the table. Its laws in [CheckoutLaws.swift](Examples/Workbench/Model/CheckoutLaws.swift) are Swift `filter` closures turned into "state is one of these". That breaks the handover rule against Swift callbacks in verified expressions and this repository's rule to keep transitions in executable IR.
2. Lean and Z3 report `PROVED` for the finite suites, but what they check is a closure certificate. The per-row law truth values in that certificate are computed by the Swift interpreter (`lawHolds` in [Certificates.swift](Tools/Sources/VungExplorer/Certificates.swift)). The backend confirms that the listed rows are closed under the listed transitions. It does not check what the law means or how the model steps. This adds little beyond the explorer's `EXHAUSTIVE`.
3. The two primitive theorems (linear bounds, rectangle containment) are real Lean and Z3 results. Nothing derives them from a model's motion or layout. The modal's containment law checks three `Double` samples.
4. Work order drifted. Lean, the cache, VungDesign tokens, benchmarks and README art were built before V-002 and V-003, the foundation of milestone M0.
5. The guarded checkout is verified, but no app executes it yet. The modal has not been ported, because `guarded-v1` has no fixed-point or rational values for its projections.

## Tickets

"Done" means every acceptance criterion of the ticket in the handover plan is met. "Partial" means code exists and at least one criterion is open. "Open" means the deliverable is not built.

| Ticket | Status | Evidence | What remains |
| --- | --- | --- | --- |
| V-001 Bootstrap | Partial | Root and Tools packages, CI jobs for macOS and Linux, a check that no production target reaches a tool. [Workflow](.github/workflows/ci.yml) · [Structure check](scripts/check_structure.py) | Swift versions are not pinned to a patch release. No CI result is recorded for `feat/guarded-ir` and Linux was not run locally. |
| V-002 Typed IR | Partial | Versioned `ModelSpec`, expression tree, canonical JSON, type checks. Tests reject wrong types, duplicate IDs, unknown opcodes and out-of-sort initial values. [Model](Sources/VungIR/Model.swift) · [Tests](Tests/VungTests/GuardedModelTests.swift) | No golden serialization file and no JSON schema for `guarded-v1`. Overflow and out-of-range values are found at dispatch or by exploration, not by the validator. No source locations. Sorts are bool, bounded int and enum only. |
| V-003 Transition semantics | Done for `guarded-v1` | `Model.dispatch` returns accepted, blocked, invalid event or trap. Tests cover pre-state updates, blocked events, out-of-sort traps, competing rules, bad payloads and overflow. Effects are returned with the committed step. [Tests](Tests/VungTests/GuardedModelTests.swift) · [Semantics](docs/SEMANTICS.md) | Tidy only: no app executes it yet, and the legacy `FiniteModel.step` with implicit stutter still exists beside it. |
| V-004 Independent laws | Partial | `Law` with invariant, pre/post and existential reachability scopes, stable IDs, type checking against a model. A law nothing exercises reports `UNKNOWN`. [Law](Sources/VungLaws/Law.swift) | No protected manifest or approval record. Assumptions are plain strings that are hashed but never evaluated, so an empty assumption domain cannot be detected. No owner or requirement reference fields. |
| V-005 Explorer | Partial | Breadth-first search, shortest trace in event count, depth and state budgets, `EXHAUSTIVE` only when the graph closes. Checks the initial state and every accepted transition. A reachable trap refutes. [Explorer](Tools/Sources/VungExplorer/ModelExplorer.swift) · [Tests](Tools/Tests/VungToolsTests/GuardedCheckoutTests.swift) | Deadlock and terminal states are not distinguished. Cycles are exercised only through the checkout graph; there is no dedicated cycle test for the guarded explorer. |
| V-006 CLI and replay | Partial | `vung check\|export checkout-guarded`, `vung replay`, exit codes 0, 1 and 2. Replay recomputes the model and law digests and confirms the final violation. [CLI](Tools/Sources/VungCLI/Guarded.swift) · [CLI contract script](scripts/check_cli.py) | No report schema, golden reports or timeout case for the guarded suite. `--report`, `--changed`, the cache and `audit` work only on the legacy suites. `init` and a spec-diff gate do not exist. |
| V-007 Checkout modal slice | Partial | Guarded checkout with stale reply, cancellation, retry and a generation-carrying reply event. Each of six injected bugs is refuted by its own law, and every transition matches the legacy table edge by edge. [Guarded checkout](Examples/Workbench/Model/GuardedCheckout.swift) | The app still runs the legacy table. The modal is not ported. Focus and hit policies, a controlled transition with linear bounds, and one model that links payment to the sheet are not built. |
| V-008 Layout and SMT | Partial | Inclusive rectangle containment in Swift and two primitive obligations checked by Z3. [Layout](Sources/VungLayout/README.md) · [Z3](Tools/Sources/VungSMT/README.md) | No lowering from a model to SMT-LIB. No geometry in `guarded-v1`. Piecewise layout, environment bounds, hit-target contracts and witness concretization are not built. The primitives are not connected to any model. |
| V-009 Motion | Partial | Manual modal ticks, retargeting from the current sample, a reduced-motion snap and exact linear samples in Swift. [Motion](Sources/VungMotion/README.md) | No model-level motion. No virtual clock, duration or interruption semantics in IR. The modal law checks samples, not a continuous path. |
| V-010 Flow | Partial | `canReach` laws in `guarded-v1` and the legacy `vung recover checkout`. Both are existential. [Recovery tests](Tools/Tests/VungToolsTests/RecoveryTests.swift) | Fairness, cycle or SCC analysis and any liveness claim. |
| V-011 Effects | Partial | Typed effect declarations. `submit` and `cancel` emit `requestPayment` and `cancelPayment` with the attempt generation. The explorer tries every `reply(generation, succeeded)` in every state, which covers late and duplicate replies. [Guarded checkout](Examples/Workbench/Model/GuardedCheckout.swift) · [Effect test](Tests/VungTests/GuardedModelTests.swift) | No effect driver, pending registry or bounded scheduler. No law reads emitted effects. No adapter integration or controlled Swift concurrency. |
| V-012 Lean | Partial | Pinned Lean 4.19.0, an axiom audit, generated closure certificates for the legacy suites and two primitive theorems. [Lean adapter](Tools/Sources/VungLean/README.md) | Theorem obligations are not generated from a model and a law (gap 2 above). No proof manifest. No lowering for `guarded-v1`. |
| V-013 Cache and composition | Partial | Content-addressed explorer cache with corruption checks and a fresh audit, for the legacy suites. [Cache design](docs/CACHING_AND_COMPOSITION.md) | Not available for guarded models. Base-revision affected checks, explainable dependency keys, general assumption discharge and trusted shared-cache reuse remain open. No parallel-write test was found. |
| V-014 Native iOS demo | Partial | Workbench iOS target with simulator UI tests recorded in the validation record. [Native conformance](docs/NATIVE_CONFORMANCE.md) | It executes the legacy table. Measured checkout-sheet geometry across environments, accessibility focus, an injected virtual clock and native replay remain open. |
| V-015 macOS workspace demo | Open | A Workbench macOS target exists, but it is not the workspace described in the handover. | Resize, focus restoration, keyboard commands and an interrupted panel, with measured geometry and focus tests. |
| V-016 Swift server demo | Open | None. The checkout model simulates payment replies locally. | Inventory and reservation service, idempotency, Postgres integration, concurrency tests and stated database assumptions. |
| V-017 Benchmarks | Partial | A synthetic cache benchmark over the legacy explorer. [Benchmark](benchmarks/README.md) | No workload for guarded models. Broader suites, physical-device frame instrumentation, scaling plots and CI budgets remain open. |
| V-018 Hardening | Partial | Package guides, a link and boundary check, digest-bound replay. [Structure check](scripts/check_structure.py) · [Review policy](docs/SPEC_POLICY.md) | Source maps, artifact-to-shipping-build binding, an independently reviewed trust and compatibility policy and a release installation matrix remain open. |

Milestones, read strictly: **M0** (V-001–006) is not complete. **M1** (V-007–011), **M2** (V-012–013) and **M3** (V-014–018) each have partial code that was built ahead of M0.

## Next, in order

1. **Run the app on the guarded checkout.** Move the Workbench app and its tests onto `GuardedCheckout` through `ModelRuntime`, with an effect driver for `requestPayment` and `cancelPayment`. Then delete `Checkout.swift`, `CheckoutLaws.swift` and the finite `checkout` suite. This tidies V-003, V-007 and V-011.
2. **Port the modal.** Add derived fields with checked fixed-point integers to `guarded-v1` so that progress and panel geometry are IR. This is groundwork for V-008 and V-009. Then delete `FiniteModel`, `FiniteLaw`, `FiniteProjections` and the `finite-*` semantics.
3. **Move the cache, `--report` interchange and `audit` onto guarded models** (V-006, V-013).
4. **Real backend lowering.** Generate SMT and Lean obligations from `ModelSpec` and `Law`, not from a truth table computed in Swift (V-008, V-012). Until then the finite-certificate results must not be presented as proofs of a law.
5. **Protected law manifest and `vung audit --spec-diff`** (V-004, V-006).
6. **Then** V-009 continuous motion, V-010 fairness, and the V-014 to V-016 examples. The macOS workspace and the Swift server are still unbuilt.

Every step keeps the handover rule: each ticket ships with a mutation that fails, or a written reason why none applies.

## Decisions intentionally left open

These need the owner. Nothing here is decided.

- **VungDesign.** Design tokens and sRGB contrast are outside the handover scope. The module is a candidate for removal or for moving into the Workbench example.
- **The restated `checkout.stale-reply`.** On `feat/guarded-ir` the requirement reads "Only a reply to the live attempt may change the order." The legacy text was "A stale reply leaves the order unchanged." The new law is at least as strong: a blocked event changes nothing by construction, and an accepted stale reply is forbidden even if it changed nothing. It is still a specification change and awaits owner review under the [specification policy](docs/SPEC_POLICY.md).
- **The status word for finite certificates.** The CLI prints `PROVED` for a Lean or Z3 certificate check on the legacy suites. Renaming or removing that status is a code change that belongs with step 4.
- **Numeric representation for geometry.** The fixed-point scale, rounding rule and overflow policy for step 2.
- Stable public DSL shape, richer effect and scheduling semantics, remote cache trust and signing, and the release support matrix.
