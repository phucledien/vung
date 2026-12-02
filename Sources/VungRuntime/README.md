# VungRuntime

Dispatch one model action at a time through `Machine`. Its state starts at the declared initial state and changes through `send(_:)`, which uses the same `FiniteModel.step` as the explorer. Add the `VungRuntime` product and your model product. This example also imports `VungModalExample`.

```swift
import VungModalExample
import VungRuntime

var machine = Machine(model: try ModalExample.model())
for action in [ModalAction.present, .tick, .dismiss] {
    try machine.send(action)
}
precondition(machine.state == .closingHalf)
precondition(ModalExample.progress(machine.state)?.value == 0.5)
```

`send` returns the new state and propagates domain errors. `Machine` is a value type. Keep the live instance under one owner for sequential dispatch. In SwiftUI, use the main-actor store to publish the result to views. [SwiftUI store](../VungSwiftUI/README.md) · [Execution semantics](../../docs/SEMANTICS.md)
