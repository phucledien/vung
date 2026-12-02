# VungWorkbenchExample

A reply for a cancelled payment attempt must leave the active retry untouched. Add the root package's `VungWorkbenchExample` and `VungRuntime` products, then replay the sequence through the model that drives the Workbench.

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

The snippet prints `complete: 1 receipt`. The model caps each order at three items and two request generations. Use `CheckoutAction.response(for:succeeded:)` to construct a reply for a captured generation, or `CheckoutAction.timeout(for:)` to construct its failure event. Payments and responses are simulated.

Run from the repository root.

```sh
swift run --package-path Tools vung check checkout --law checkout.stale-reply
swift run --package-path Tools vung check checkout --all
swift run --package-path Tools vung recover checkout
```

The five state and edge laws each close 120 reachable states and 1,560 action edges on the baseline. The separate recovery check asks whether each reachable pending checkout has *some* path to retry or completion. [Checkout contract](../SPEC.md) · [Run the app](../README.md)
