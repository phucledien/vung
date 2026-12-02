# VungLogic

Describe a requirement independently of the transitions it constrains. Add the `VungLogic` product to your model or specification target. Use `Invariant` for state membership and `FiniteLaw` when a requirement reads projected fields, inspects an edge, or follows a fixed action sequence.

```swift
import VungLogic

enum Phase: String, Codable, Sendable { case idle, active, invalid }
let valid = Invariant<Phase>(
    id: "session.valid",
    requirement: "The session stays in a valid phase.",
    predicate: .not(.oneOf([.invalid]))
)
precondition(!valid.predicate.holds(in: .invalid))
```

The snippet evaluates one state. Pass the invariant and model to the development explorer to check reachable states. For a `FiniteLaw`, choose the scope from the requirement.

| Scope | Accessible inputs | Example |
| --- | --- | --- |
| `.state` | Source state and fields | Only the visible modal accepts input |
| `.edge` | Source, action, target and their fields | Reversing preserves sampled progress |
| `.path` | Both endpoints of the supplied continuation | Two ticks finish uninterrupted closing |

Run `swift run --package-path Tools vung check modal --law modal.reversal` from the repository root for the edge example. [Independent modal laws](../../Examples/Modal/Model/ModalLaws.swift) · [Explorer usage](../../Tools/Sources/VungExplorer/README.md) · [Specification policy](../../docs/SPEC_POLICY.md)

To require a path to a goal from every reachable source state, use `FiniteRecoveryLaw` and supply the source and goal sets. The checkout recovery law selects pending orders as sources and retry or completion as goals. [Checkout laws](../../Examples/Workbench/Model/CheckoutLaws.swift)
