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

For a guarded model, `ModelRuntime` owns the state and `dispatch` returns the outcome. An accepted step is committed before you receive its effect requests. [Guarded models](../VungIR/README.md)

- `dispatch` returns `.accepted`, `.blocked`, `.invalidEvent` or `.trap`. Only an accepted event changes the state.
- An accepted step carries the effects the rule asked for. Your code performs them and reports what happened as a new event. The model never does I/O itself.
- Keep one owner for the runtime, such as a main-actor object, so events are handled one at a time.

```swift
import VungIR
import VungRuntime
import VungWorkbenchExample

var runtime = ModelRuntime(model: try GuardedCheckout.model())
for event in ["add", "openCart", "forward", "forward"] { runtime.dispatch(Event(event)) }
guard case .accepted(let step) = runtime.dispatch(Event("submit")) else { fatalError() }
precondition(step.effects == [EffectRequest("requestPayment", ["generation": 1])])
```

`send` returns the new state and propagates domain errors. `Machine` is a value type. Keep the live instance under one owner for sequential dispatch. In SwiftUI, use the main-actor store to publish the result to views. [SwiftUI store](../VungSwiftUI/README.md) · [Execution semantics](../../docs/SEMANTICS.md)
