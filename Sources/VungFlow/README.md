# VungFlow

At most one destination can be selected. Add the independent `VungFlow` product and use `ExclusiveRoute<Destination>` when projecting a model state into navigation. Its `destination` is read-only.

```swift
import VungFlow

enum Destination: Hashable, Sendable { case checkout, receipt }
let hidden = ExclusiveRoute<Destination>()
let paying = ExclusiveRoute(Destination.checkout)
precondition(hidden.destination == nil && paying.destination == .checkout)
```

To close or replace a destination, send an action to your model and derive a new route from the resulting state. Keep rules for allowed navigation in that model. The modal projects `hasRoute` from its state and checks the independent `modal.route` law across reachable states. [Modal model and walkthrough](../../Examples/Modal/Model/README.md) · [Modal laws](../../Examples/Modal/Model/ModalLaws.swift)
