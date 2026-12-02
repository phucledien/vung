<p align="center">
  <img src="assets/hero.svg" alt="Vung. Don't just build it. Prove it." width="100%" />
</p>

# Vung

Vung (Vietnamese **vững**, “steadfast”) is an experimental Swift toolkit for checking interactive behavior. Define what a user can do in a typed model, write independent laws about what should happen, and execute the same model in your app. For example, a cancelled checkout request can finish after a retry. Vung checks whether that late reply can change the new order.

The runtime ships as independently selectable SwiftPM products. A separate development package explores the finite model, produces counterexamples you can replay, and runs optional Lean and Z3 checks. SwiftUI tests measure what the native view actually renders. [Architecture](ARCHITECTURE.md) · [Handover comparison](docs/HANDOVER.md)

![The same typed model feeds the development verifier and Swift runtime. Independent laws feed the verifier, and the runtime drives the native adapter.](assets/architecture.svg)

## Quick start

From a checkout of this repository with Swift 6, run a small model check.

```sh
swift run --package-path Tools vung check modal --all
```

The six modal laws each report `EXHAUSTIVE` over 6 reachable states and 18 action edges. Change the opening panel’s dismiss transition and the validity law returns the witness `present → tick → dismiss`. The walkthrough shows the state graph and the corresponding layout, route and motion samples. [Illustrated walkthrough](Examples/Modal/Model/README.md) · [CLI usage and replay](Tools/Sources/VungCLI/README.md)

To use a product, add Vung to your package dependencies and select the libraries your target imports.

```swift
// Package dependencies
.package(url: "https://github.com/phucledien/vung.git", branch: "main")

// Target dependencies
.product(name: "VungLogic", package: "vung"),
.product(name: "VungRuntime", package: "vung")
```

## Package guides

| Product | Use it to |
| --- | --- |
| [VungCore](Sources/VungCore/README.md) | Declare finite states, actions, transitions and typed projections. |
| [VungRuntime](Sources/VungRuntime/README.md) | Dispatch actions through a state-owning machine. |
| [VungLogic](Sources/VungLogic/README.md) | Define independent laws over states, edges and fixed action sequences. |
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
| Modal | Present, interrupt and reverse a panel using manual ticks. [Model and pictures](Examples/Modal/Model/README.md) · [Native demo](Examples/Modal/App/Sources/VungModalDemo/README.md) |
| Workbench | Cancel a checkout, retry, then deliver the stale reply. The iOS and macOS apps also include motion and control galleries. [Run the app](Examples/Workbench/README.md) · [Run the checkout model](Examples/Workbench/Model/README.md) |

A finite explorer result covers its declared states, actions and bounds. `PROVED` identifies a separate solver or kernel result with its assumptions. A native observation is `TESTED` for the recorded platform and input. The package declares macOS 14 and iOS 17 deployment minimums. [Evidence policy](docs/PROOF_POLICY.md) · [Tested platforms](docs/VALIDATION.md)

[Implementation plan](PLAN.md) · [Semantics](docs/SEMANTICS.md) · [Contributor workflow](docs/AGENT_WORKFLOW.md) · [Benchmarks](benchmarks/README.md) · [MIT license](LICENSE)
