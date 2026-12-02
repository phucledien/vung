<p align="center">
  <a href="assets/logo.svg"><img src="assets/hero.svg" alt="Vung. Don't just build it. Prove it. Agent-native verification for Swift applications." width="100%" /></a>
</p>

<p align="center">
  <a href="https://github.com/phucledien/vung/actions/workflows/ci.yml"><img src="https://github.com/phucledien/vung/actions/workflows/ci.yml/badge.svg?branch=main" alt="Starter checks on main" /></a>
  <img src="https://img.shields.io/badge/Swift-6.0%2B-F05138?logo=swift&amp;logoColor=white" alt="Swift 6.0 or later" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-78C99C" alt="MIT license" /></a>
</p>

<p align="center">
  <a href="#quick-start">Quick start</a> ·
  <a href="#verification-walkthrough">Demo</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="PLAN.md">Roadmap</a> ·
  <a href="#documentation">Docs</a>
</p>

Vung, from Vietnamese **vững** (solid or steadfast), is an experimental,
agent-native Swift verification framework for interactive applications. Write
the laws independently, then verify and run the same executable model. The
starter checks a finite modal invariant and drives a native SwiftUI demo.

## Verification walkthrough

The same interruptible modal gives Logic, UI / Layout, Flow, and Motion a
concrete behavior to check. The GIF walks through one illustrated example per
domain. Open an example below to inspect it at your own pace.

<p align="center">
  <img src="assets/modal-demo.gif" alt="Four illustrated verification examples: a state graph, viewport containment, route snapshots, and a plot of sampled progress." width="100%" />
</p>

[Static preview](assets/modal-demo-preview.png) · [Generated evidence](assets/verification-evidence.json) · [Modal specification](Examples/Modal/SPEC.md)

<details>
<summary><strong>Logic</strong> · The dismiss event must never reach an invalid state</summary>

![State graph showing present, tick, and dismiss ending at closingHalf, with a faulty dismiss edge branching to invalid.](assets/example-logic.png)

The explorer checks all 6 reachable states and 18 edges in the original model.
Swap one dismiss edge and it returns `REFUTED` with the replayable trace
`present → tick → dismiss`.

</details>

<details>
<summary><strong>UI / Layout</strong> · Moving the panel 40 points right makes it overflow</summary>

![Two 320 by 640 point viewports. The original panel ends at x=300. The shifted panel ends at x=340, 20 points outside the viewport.](assets/example-layout.png)

The same containment check accepts the original model rectangle and rejects
the shifted rectangle. The illustrated viewport is fixed at 320 × 640 points.

</details>

<details>
<summary><strong>Flow</strong> · The modal keeps its route during reversal</summary>

![Four screen snapshots show no route while hidden, an active modal route while opening and reversing, then no route when hidden again.](assets/example-flow.png)

The runtime trace keeps the modal route active while the panel reverses. It
clears the route once the modal reaches the hidden state.

</details>

<details>
<summary><strong>Motion</strong> · Reversing twice preserves the halfway sample</summary>

![Discrete progress plot across present, tick, dismiss, present, and tick. The three middle samples stay at 0.5.](assets/example-motion.png)

Dismiss at progress 0.5, then present again. Both events preserve the sampled
position. The next tick advances progress to 1.0.

</details>

Logic uses exhaustive finite exploration. UI / Layout, Flow, and Motion use
sampled model checks. [Regenerate the walkthrough](assets/README.md).

## Quick start

Requires Swift 6. The native demo requires macOS and an Apple SDK. The package
declares macOS 14 and iOS 17 minimums. See [tested platforms](docs/VALIDATION.md).

```sh
git clone https://github.com/phucledien/vung.git
cd vung
swift test
swift test --package-path Tools
swift run --package-path Tools vung check modal
swift run --package-path Examples/Modal/App VungModalDemo
```

The explorer returns a JSON report. Its key fields for the starter modal are:

```json
{
  "law": "modal.valid-state",
  "status": "EXHAUSTIVE",
  "visitedStates": 6,
  "checkedTransitions": 18
}
```

`EXHAUSTIVE` means the checker closed the reachable state graph and confirmed
that the invariant holds under the reported assumptions. Native rendering,
liveness and continuous time are outside that check's scope. A deliberately
broken transition produces the counterexample `present → tick → dismiss`,
which the test suite replays through the runtime.

## Architecture

<p align="center">
  <img src="assets/architecture.svg" alt="Independent laws and executable typed IR feed development verification. The same IR feeds the Swift runtime and native SwiftUI adapter." width="100%" />
</p>

The model defines **what can happen**. Independent laws define **what must
hold**. The explorer and runtime share one typed transition table. The SwiftUI
adapter observes runtime state. Development tools live in a separate Swift
package, so production targets can ship without a solver.
[Architecture details](ARCHITECTURE.md) · [Trust boundaries](docs/TRUST_BOUNDARIES.md)

### Adopt one product at a time

| Product | Starter building block | Vung dependencies |
| --- | --- | --- |
| `VungLogic` | Inspectable finite-state predicates | Core |
| `VungLayout` | Finite rectangles and containment | None |
| `VungFlow` | Zero-or-one destination | Core |
| `VungMotion` | Validated progress and sampled linear interpolation | None |

The package also exports `VungCore`, `VungRuntime`, `VungSwiftUI`, and the
example-only `VungModalExample`. Select products in your application's
`Package.swift` target dependencies:

```swift
.product(name: "VungLogic", package: "vung"),
.product(name: "VungRuntime", package: "vung")
```

### Evidence and limits

| Status | What it says |
| --- | --- |
| `EXHAUSTIVE` | The supported invariant holds on a closed, declared finite graph. |
| `BOUNDED` | The property held through the named bound. |
| `TESTED` | Named samples or observations passed. |
| `REFUTED` | A concrete violation was found. |
| `PROVED` | An obligation was discharged by a named proof or solver trust basis. Reserved for future backends. |

Current native evidence covers adapter replay and a hosting smoke test. Layout
and motion projections are Swift functions with finite sample tests. The
interpreter remains part of the trusted base. See the [proof policy](docs/PROOF_POLICY.md)
for inconclusive outcomes and acceptance rules.

<details>
<summary>Backend availability and future commands</summary>

```sh
swift run --package-path Tools vung check modal --backend lean
swift run --package-path Tools vung check modal --backend z3
```

Both report `UNSUPPORTED` and exit 2. The current CLI supports `check modal`.
Commands such as `prove`, `audit`, `replay`, and `check --changed` are on the
roadmap, along with continuous motion proofs, symbolic projections and
incremental caching. APIs are experimental and subject to change.

</details>

## Documentation

| Start here | Go deeper |
| --- | --- |
| [Implementation plan](PLAN.md) | [Validation record](docs/VALIDATION.md) |
| [Architecture](ARCHITECTURE.md) | [Typed IR evolution](docs/IR.md) |
| [Execution semantics](docs/SEMANTICS.md) | [Trust boundaries](docs/TRUST_BOUNDARIES.md) |
| [Specification policy](docs/SPEC_POLICY.md) | [Proof and evidence policy](docs/PROOF_POLICY.md) |
| [Agent workflow](docs/AGENT_WORKFLOW.md) | [Caching and composition](docs/CACHING_AND_COMPOSITION.md) |
| [Modal specification](Examples/Modal/SPEC.md) | [Native conformance](docs/NATIVE_CONFORMANCE.md) |

<details>
<summary>Repository map</summary>

```text
Sources/           Production products and SwiftUI adapter
Tests/             Runtime, projection, adapter and hosting checks
Tools/             Explorer, JSON CLI and backend targets
Examples/Modal/    Shared model, specification and native demo
docs/              Semantics, trust boundaries and working policies
assets/            README artwork, animation and trace
scripts/           Checks and asset generation
.github/workflows/ macOS and Linux starter checks
```

</details>

## Contributing and license

Start with [AGENTS.md](AGENTS.md) and the relevant specification. Vung is
released under the [MIT License](LICENSE).
