<p align="center">
  <a href="assets/logo.svg"><img src="assets/hero.svg" alt="Vung. Don't just build it. Prove it. Agent-native verification for Swift applications." width="100%" /></a>
</p>

<p align="center">
  <a href="https://github.com/phucledien/vung/actions/workflows/ci.yml"><img src="https://github.com/phucledien/vung/actions/workflows/ci.yml/badge.svg?branch=main" alt="Vung checks on main" /></a>
  <img src="https://img.shields.io/badge/Swift-6.0%2B-F05138?logo=swift&amp;logoColor=white" alt="Swift 6.0 or later" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-78C99C" alt="MIT license" /></a>
</p>

<p align="center">
  <a href="#quick-start">Quick start</a> ·
  <a href="#workbench">Workbench</a> ·
  <a href="#swift-examples">Swift examples</a> ·
  <a href="#benchmark">Benchmark</a> ·
  <a href="#verification-walkthrough">Demo</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="PLAN.md">Roadmap</a> ·
  <a href="#documentation">Docs</a>
</p>

Vung, from Vietnamese **vững** (solid or steadfast), is an experimental,
agent-native Swift verification framework for interactive applications. Write
the laws independently, then verify and run the same executable model. The
modal example checks six finite laws and drives a native SwiftUI demo.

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

The illustrated walkthrough records starter samples. The current CLI checks
all six modal laws on the closed finite model. [Regenerate the walkthrough](assets/README.md).

## Quick start

Requires Swift 6. The native demo requires macOS and an Apple SDK. The package
declares macOS 14 and iOS 17 minimums. See [tested platforms](docs/VALIDATION.md).

```sh
git clone https://github.com/phucledien/vung.git
cd vung
swift test
swift test --package-path Tools
swift run --package-path Tools vung check modal --all
swift run --package-path Examples/Modal/App VungModalDemo
```

Use `--all` for the six law reports, `--law modal.reversal` for one law, or
omit both options for the validity report. Each law report includes its scope,
bounds, SHA-256 identities and provenance. For example, the validity report
includes these fields.

```json
{
  "law": "modal.valid-state",
  "status": "EXHAUSTIVE",
  "visitedStates": 6,
  "checkedTransitions": 18
}
```

`EXHAUSTIVE` means the checker closed the reachable state graph and confirmed
that the named law holds under the reported assumptions. This covers model
states, action edges, and the fixed two-tick completion paths. Use canonical
export to inspect the model or to check a candidate against the same laws.

```sh
swift run --package-path Tools vung export modal > modal.json
swift run --package-path Tools vung check modal --all --model-file modal.json --replay-dir replays
```

For a refuted candidate, the report names a replay file. Run
`swift run --package-path Tools vung replay replays/modal.valid-state.replay.json`
to reproduce the violation through the runtime.

## Workbench

Open the Xcode project on macOS and run `VungWorkbench_macOS` on My Mac or
`VungWorkbench_iOS` on an iPhone or iPad simulator.

```sh
open Examples/Workbench/App/VungWorkbench.xcodeproj
swift run --package-path Tools vung check checkout --all
```

| Example | Try it |
| --- | --- |
| Checkout | Cancel a pending payment, retry, and deliver the old success while the new attempt is pending. |
| Motion | Reverse a moving panel, then inspect exact panel coordinates at any supported fraction. |
| Components | Edit a setting with the shared button and card styles. Disable editing to inspect the control state. |

[Workbench guide](Examples/Workbench/README.md) · [Example laws and test cases](Examples/Workbench/SPEC.md)

## Swift examples

Add `.package(url: "https://github.com/phucledien/vung.git", branch: "main")`
to your Swift package dependencies. Add the `Vung` product to the target for
these examples and also add `VungWorkbenchExample` for the checkout snippet.
Run the checkout and motion snippets as separate SwiftPM executables. Use the
card in an iOS or macOS SwiftUI target.

### Ignore a late checkout reply

A reply for a cancelled payment attempt must leave the active retry unchanged.
Replay that sequence through the same model that drives the Workbench.

```swift
import VungRuntime
import VungWorkbenchExample

var checkout = Machine(model: try Checkout.model())
let actions: [CheckoutAction] = [
    .add, .openCart, .forward, .forward, .submit, .cancel, .submit,
]
for action in actions {
    try checkout.send(action)
}

let pending = checkout.state
let afterLateReply = try checkout.send(.successFirst)
precondition(pending.route == .submitting && afterLateReply == pending)

let completed = try checkout.send(.successSecond)
precondition(completed.route == .complete && completed.receipts == 1)
print("\(completed.route.rawValue): \(completed.receipts) receipt")
```

The snippet prints `complete: 1 receipt`. The CLI checks the same stale-reply
law across all 120 reachable states and 1,560 action edges. [Checkout model and laws](Examples/Workbench/Model/Checkout.swift)

```sh
swift run --package-path Tools vung check checkout --law checkout.stale-reply
```

### Sample a contained panel

Move a fixed-size panel between two positions inside the viewport.
`ContainedPanelMotion` checks the endpoints and dimensions at construction.

```swift
import Vung
import VungLayout
import VungMotion

guard let viewport = IntegralRect(x: 0, y: 0, width: 320, height: 640),
      let start = IntegralRect(x: 20, y: 400, width: 280, height: 240),
      let end = IntegralRect(x: 20, y: 200, width: 280, height: 240),
      let motion = ContainedPanelMotion(viewport: viewport, from: start, to: end),
      let halfway = MotionFraction(500) else {
    fatalError("Invalid panel geometry or sample fraction.")
}

let panel = motion.sample(at: halfway)
print(panel.x.logicalPoints, panel.y.logicalPoints)
```

The midpoint prints `20.0 300.0` in logical points. [Exact layout inspector](Examples/Workbench/App/Sources/MotionView.swift)

### Apply the Workbench design tokens

Wrap a review action in a shared card and button style. The button style applies
a minimum 44-point target in both dimensions.

```swift
import SwiftUI
import VungSwiftUI

struct ReviewOrderCard: View {
    let canReview: Bool
    let onReview: () -> Void

    var body: some View {
        VungCard {
            Button("Review order", action: onReview)
                .buttonStyle(VungButtonStyle())
                .disabled(!canReview)
        }
    }
}
```

[Workbench component gallery](Examples/Workbench/App/Sources/ComponentView.swift)

## Benchmark

One Swift 6.4.2 debug run on Apple Silicon macOS 27.0.1 repeated a small finite
modal law with distinct obligation IDs. Timings cover checking and cache work
after key construction. [Validation record](docs/VALIDATION.md#synthetic-explorer-benchmark)

| Obligations | Cold cache with writes | Warm cache with integrity checks | Fresh check |
| --- | ---: | ---: | ---: |
| 10 | 24 ms | 5 ms | 1 ms |
| 100 | 136 ms | 43 ms | 19 ms |
| 1,000 | 1,236 ms | 364 ms | 113 ms |

Fresh checks were faster at every size in this workload. Disk access and digest
verification cost more than rechecking the small graph.

```sh
swift run --package-path Tools vung benchmark
```

## Architecture

<p align="center">
  <img src="assets/architecture.svg" alt="Independent laws and executable typed IR feed development verification. The same IR feeds the Swift runtime and native SwiftUI adapter." width="100%" />
</p>

The model defines **what can happen**. Independent laws define **what must
hold**. The explorer and runtime share a typed transition table and projection
interpreter. The SwiftUI adapter observes runtime state. Development tools live in a separate Swift
package, so production targets can ship without a solver.
[Architecture details](ARCHITECTURE.md) · [Trust boundaries](docs/TRUST_BOUNDARIES.md)

### Adopt one product at a time

| Product | Building block | Vung dependencies |
| --- | --- | --- |
| `VungLogic` | Inspectable state, edge and fixed-action path laws | Core |
| `VungLayout` | Finite and checked integral rectangles | None |
| `VungFlow` | Zero-or-one destination | Core |
| `VungMotion` | Reversible segments, progress, and exact fixed-denominator interpolation | None |
| `VungConcurrency` | Single active request with generation-checked replies | None |
| `VungDesign` | Spacing, interaction targets and sRGB contrast calculations | None |
| `VungSwiftUI` | Observable model store and reusable controls | Core, Runtime, Design |
| `Vung` | All production modules and checked motion/layout composition | Core, Layout, Motion |

Select products in your application's `Package.swift` target dependencies.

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
| `REFUTED` | A concrete violation was replayed. |
| `PROVED` | An obligation was discharged by a named proof or solver trust basis. |

Native evidence includes macOS geometry measurements of the demo view. Native
observations retain TESTED status. The interpreter remains part of the trusted
base, and the model uses manual ticks and discrete progress samples. See the [proof policy](docs/PROOF_POLICY.md)
for inconclusive outcomes and acceptance rules.

### Proofs and incremental checks

Place Z3 and Lean 4.19.0 on PATH or use `VUNG_Z3` and `VUNG_LEAN` to set
their absolute executable paths. Missing tools produce UNSUPPORTED.

```sh
swift run --package-path Tools vung check modal --all --backend lean
swift run --package-path Tools vung prove primitives --backend z3
swift run --package-path Tools vung check checkout --all --changed
swift run --package-path Tools vung audit checkout
```

Proof reports name the solver or kernel, the emitted source, and the applicable
assumptions. Exact-real primitive proofs describe the declared mathematical
model. AppKit and Simulator results use TESTED evidence. See the
[proof policy](docs/PROOF_POLICY.md) and [cache design](docs/CACHING_AND_COMPOSITION.md).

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
Examples/Workbench/ iOS and macOS app with checkout, motion and components
docs/              Semantics, trust boundaries and working policies
assets/            README artwork, animation and trace
scripts/           Checks and asset generation
.github/workflows/ macOS, iOS build and Linux checks
```

</details>

## Contributing and license

Start with [AGENTS.md](AGENTS.md) and the relevant specification. Vung is
released under the [MIT License](LICENSE).
