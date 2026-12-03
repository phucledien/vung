# VungLaws

State requirements over the fields of a [VungIR](../VungIR/README.md) model. A law is data, lives apart from the transitions, and never reads how a rule is written.

```swift
import VungIR
import VungLaws

let laws: [Law] = [
    .invariant("checkout.nonempty-order", "Delivery and payment require a nonempty cart.",
               (.state("route") .== .tag("cart")) || .state("quantity") > 0),
    .prePost("checkout.stale-reply", "Only a reply to the live attempt may change the order.", on: "reply",
             .state("active") && (.param("generation") .== .state("generation"))),
    .canReach("checkout.recover", "Every pending payment has a path to retry or completion.",
              from: .state("route") .== .tag("submitting"), to: .state("route") .== .tag("retry")),
]
```

| Scope | Holds when |
| --- | --- |
| `invariant` | The predicate is true in every reachable state. |
| `prePost` | The predicate is true for every accepted transition, optionally of one event. `state` reads the state before, `next` the state after, `param` the event payload. |
| `canReach` | Every reachable state matching `from` has some path to a state matching `to`. This is existential: it does not promise that progress happens. |

`validate(against:)` type-checks a law against a model. Only `prePost` may use `next`, and `param` needs a named event. The explorer reports how many times a law was exercised; a law nothing exercises comes back `UNKNOWN`, not as a success. [Explorer](../../Tools/Sources/VungExplorer/README.md)
