# VungCore

Declare the states and actions once, then give the same transition table to the runtime and the explorer. Add the `VungCore` product to the target that defines your model.

```swift
import VungCore

enum Door: String, Codable, CaseIterable, Sendable { case closed, open }
enum Input: String, Codable, CaseIterable, Sendable { case open, close }

let model = try FiniteModel(
    states: Door.allCases, actions: Input.allCases, initial: .closed,
    transitions: [.init(.closed, .open, .open), .init(.open, .close, .closed)]
)
let next = try model.step(from: .open, action: .open)
precondition(next == .open)
```

A missing row leaves the state unchanged. An undeclared state or action throws. Construction rejects duplicate domain entries, duplicate rows for a state/action pair, and transitions outside the domain. Keep state and action identities stable, and preserve action order when reproducing a shortest trace.

Use `FiniteProjections` to derive named scalar and Boolean fields. Declare scalar bindings in dependency order, validate them against the model's states, then call `observe(_:)` to obtain the values for one state. The modal uses a scalar projection for its panel position and a Boolean projection to enable input. [Modal projections](../../Examples/Modal/Model/ModalModel.swift) · [IR format](../../docs/IR.md) · [Execution semantics](../../docs/SEMANTICS.md)
