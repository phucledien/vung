# VungWorkbenchExample

A reply for a cancelled payment attempt must leave the active retry untouched. This product holds the checkout twice during migration: `GuardedCheckout`, written as `guarded-v1` data, and the legacy `Checkout` finite table. The guarded model is the one to build on. The Workbench app still runs the legacy table.

## Guarded checkout

Add the root package's `VungWorkbenchExample`, `VungIR` and `VungRuntime` products.

```swift
import VungIR
import VungRuntime
import VungWorkbenchExample

var checkout = ModelRuntime(model: try GuardedCheckout.model())
for event in ["add", "openCart", "forward", "forward", "submit", "cancel", "submit"] {
    checkout.dispatch(Event(event))
}

let pending = checkout.state
let lateReply = checkout.dispatch(Event("reply", ["generation": 1, "succeeded": true]))
precondition(lateReply == .blocked && checkout.state == pending)

guard case .accepted(let step) = checkout.dispatch(Event("reply", ["generation": 2, "succeeded": true])) else {
    fatalError()
}
precondition(step.state["route"] == "complete" && step.state["receipts"] == 1)
print("\(step.state["route"]!): \(step.state["receipts"]!) receipt")
```

The snippet prints `complete: 1 receipt`. The late reply for attempt 1 is blocked, so nothing changes. `reply` is one event with a `generation` and a `succeeded` parameter. `submit` and `cancel` emit `requestPayment` and `cancelPayment` effect requests; nothing executes them yet. The model caps each order at three items and two attempts. [Model and laws](GuardedCheckout.swift)

```sh
swift run --package-path Tools vung check checkout-guarded --law checkout.stale-reply
swift run --package-path Tools vung check checkout-guarded --all
```

The six laws each report `EXHAUSTIVE` over 120 reachable states, 294 accepted transitions and 1,266 blocked events. They are four invariants, the pre/post law `checkout.stale-reply` and the existential recovery law `checkout.recover`. A test confirms that the guarded model reaches exactly the same 120 states as the legacy table. [Differential and mutation tests](../../../Tools/Tests/VungToolsTests/GuardedCheckoutTests.swift) · [Checkout contract](../SPEC.md)

## Legacy finite table

`Checkout.model()` enumerates a hand-written Swift `switch` into a state × action table, and `CheckoutLaws` turns Swift `filter` closures into state sets. Neither is expressed in IR. Both are pending removal once the app runs on the guarded model. Add the `VungWorkbenchExample` and `VungRuntime` products to replay the same sequence through the table that drives the Workbench today.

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

The five state and edge laws each close 120 reachable states and 1,560 action edges on the baseline. The edge count includes stutters. The separate recovery check asks whether each reachable pending checkout has *some* path to retry or completion. [Checkout contract](../SPEC.md) · [Run the app](../README.md)
