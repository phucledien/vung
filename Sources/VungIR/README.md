# VungIR

Describe behavior as a guarded transition model made only of data: typed state fields, events with typed parameters, rules with a guard and simultaneous updates, and the effects a rule requests. The runtime and the explorer both execute `Model.dispatch`. Semantics version `guarded-v1`.

```swift
import VungIR

let count = Expr.state("count")
let model = try Model(ModelSpec(
    id: "counter",
    state: [StateDecl("count", .int(min: 0, max: 2), initial: 0)],
    events: [EventDecl("increment")],
    effects: [EffectDecl("announce", [ParameterDecl("previous", .int(min: 0, max: 2))])],
    transitions: [
        Transition("increment", on: "increment", when: count < 2,
                   set: ["count": count + 1],
                   emit: [Emit("announce", ["previous": count])]),
    ]
))

guard case .accepted(let step) = model.dispatch(Event("increment"), in: model.initial) else { fatalError() }
precondition(step.state["count"] == 1)
precondition(step.effects == [EffectRequest("announce", ["previous": 0])])
```

The operators build an expression tree. `count < 2` is an `Expr`, never a `Bool`, so a guard cannot hide host-language logic. Compare with `.==` and `.!=`.

## What dispatch returns

| Outcome | Meaning |
| --- | --- |
| `accepted` | Exactly one rule of the event was enabled. You get the next state and the effect requests together. |
| `blocked` | No rule was enabled. Nothing changes and nothing is emitted. |
| `invalidEvent` | Unknown event, or a payload outside its declared sort. It never reaches a rule. |
| `trap` | The model is undefined here: two rules enabled at once, 64-bit overflow, or a value outside the sort of its field. Nothing changes. The explorer reports a reachable trap as a violation. |

Updates and effect arguments all read the state before the event, so `x := y, y := x` swaps. `Model.init` rejects duplicate IDs, unknown references, ill-typed expressions, two updates of one field and initial values outside their sort.

## Serialized form

`ModelSpec` is `Codable`. Expressions encode as `{"state":"count"}`, `{"lit":1}` or `{"op":"add","args":[…]}`; an unknown opcode fails to decode. `vung export checkout-guarded` prints a complete example.

Sorts are `bool`, a bounded `int` and a finite `enum`. Records, optionals, collections, rationals and time are not part of `guarded-v1`. [Laws](../VungLaws/README.md) · [Runtime](../VungRuntime/README.md) · [Checkout as a guarded model](../../Examples/Workbench/Model/GuardedCheckout.swift)
