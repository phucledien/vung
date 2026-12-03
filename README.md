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

The six modal laws each report `EXHAUSTIVE` over 6 reachable states and 18 action edges. [Illustrated walkthrough](Examples/Modal/Model/README.md)

To use a product, add Vung to your package dependencies and select the libraries your target imports.

```swift
// Package dependencies
.package(url: "https://github.com/phucledien/vung.git", branch: "main")

// Target dependencies
.product(name: "VungLogic", package: "vung"),
.product(name: "VungRuntime", package: "vung")
```

## From a law to a CI proof

### 1. Declare the requirement

Only a fully visible modal may accept input. The state law below requires the model’s `canInteract` projection to agree with whether the current state is `.visible`. The SwiftUI view uses that same projection to enable its Dismiss button and allow hit testing. [Modal specification](Examples/Modal/SPEC.md) · [Law source](Examples/Modal/Model/ModalLaws.swift) · [SwiftUI view](Examples/Modal/App/Sources/VungModalUI/ModalViewport.swift)

```swift
public static let interaction = ModalLaw(
    id: "modal.interaction",
    requirement: "Only the visible state allows interaction.",
    scope: .state,
    predicate: .equivalent(
        .read(.stateIs(.source, .visible)),
        .read(.field(.source, .canInteract))
    )
)
```

`ModalLaw` is the modal’s typed `FiniteLaw`. `ModalLaws.all` registers the laws with the CLI’s `modal` suite. State laws read one state, while edge laws can compare the state before and after an action. [Model and projections](Examples/Modal/Model/ModalModel.swift) · [CLI suite registration](Tools/Sources/VungCLI/main.swift)

### 2. Check the model locally

Run from the repository root with Swift 6.

```sh
swift run --package-path Tools vung check modal --law modal.interaction
```

The JSON output includes these fields.

```json
{
  "law": "modal.interaction",
  "status": "EXHAUSTIVE",
  "visitedStates": 6,
  "checkedTransitions": 18
}
```

Use the same command with another suite and law ID to check a different requirement.

| Use case | Suite | Law ID | Requirement |
| --- | --- | --- | --- |
| State logic | `modal` | `modal.valid-state` | The invalid state is unreachable. |
| UI layout | `modal` | `modal.containment` | At modeled samples the panel fits inside the 320 × 640 viewport. |
| Navigation | `modal` | `modal.route` | The hidden modal has no route and an active modal has one. |
| Motion | `modal` | `modal.reversal` | Reversing direction preserves the current progress sample. |
| Async checkout | `checkout` | `checkout.stale-reply` | A late payment reply for an earlier attempt leaves the current state unchanged. |

### 3. Check the generated certificate with Lean

Put Lean 4.19.0 on `PATH` or set `VUNG_LEAN` to its absolute executable path.

```sh
swift run --package-path Tools vung check modal --law modal.interaction \
  --backend lean --artifact-dir .build/readme-proofs/lean
```

The JSON output includes the proof status and trust basis.

```json
{
  "law": "modal.interaction",
  "status": "PROVED",
  "provenance": { "trustBasis": "lean-kernel" }
}
```

Vung explores the finite graph, writes the generated `.lean` file, and runs Lean. The full report records the artifact path and SHA-256 so you can locate it and run Lean on it again. The certificate relies on the Swift interpreter’s finite law truth table and the generator’s representation of the transition relation. Native geometry and input behavior have separate macOS tests. [Lean backend](Tools/Sources/VungLean/README.md) · [Native conformance](docs/NATIVE_CONFORMANCE.md)

### 4. Run the CI proof script

With Lean 4.19.0, Z3, and Python’s `jsonschema` installed, run the same proof regression script as the GitHub Actions `proofs` job. Z3 can be on `PATH` or configured with `VUNG_Z3`.

```sh
python3 scripts/check_cli.py --with-proofs --validate-schemas
```

```text
CLI contract passed for both suites, bounds, canonical export, interchange reports, replay, and incremental audit.
```

The script requires `PROVED` from Lean and Z3 for both suites and for the standalone motion and layout obligations. It also injects a faulty modal transition and requires `REFUTED` with the replay `present → tick → dismiss`. For `vung check`, exit `0` means the selected checks succeeded, `1` means a law was refuted, and `2` covers unsupported, inconclusive, or invalid runs. The GitHub Actions workflow runs on pushes and pull requests and also checks the finite suites on Linux and native modal geometry on macOS. [CI workflow](.github/workflows/ci.yml) · [Proof script](scripts/check_cli.py) · [Evidence policy](docs/PROOF_POLICY.md)

## Package guides

| Product | Use it to |
| --- | --- |
| [VungCore](Sources/VungCore/README.md) | Declare finite states, actions, transitions and typed projections. |
| [VungIR](Sources/VungIR/README.md) | Declare typed fields, parameterized events, guarded rules and effects as data. |
| [VungLaws](Sources/VungLaws/README.md) | State invariants, pre/post conditions and recovery over model fields. |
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
