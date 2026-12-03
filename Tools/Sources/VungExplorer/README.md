# VungExplorer

Check a law from the initial state across the reachable graph. The `VungExplorer` library product belongs to the separate `Tools` package. Add it to a development target. The first example also needs the root package's `VungWorkbenchExample` product.

## Guarded models

```swift
import VungExplorer
import VungWorkbenchExample

let model = try GuardedCheckout.model()
for law in GuardedCheckout.laws {
    let result = try ModelExplorer.check(model, law: law)
    print(law.id, result.status.rawValue, result.visitedStates, result.acceptedTransitions, result.activations)
}
```

Each line prints `EXHAUSTIVE 120 294` and an activation count: 120 for the four invariants, 24 for `checkout.stale-reply`, 12 for `checkout.recover`. `ModelExplorer.check` dispatches every admissible event in every reachable state. An accepted step is an edge and a blocked event is not. A reachable trap refutes the law with a reason that starts with `Definedness`. A law with zero activations yields `UNKNOWN`. Truncation by depth yields `BOUNDED` and truncation by state budget yields `UNKNOWN`. The defaults are depth 64 and 100,000 states.

Given a refuted result, `ModelWitness(model:law:result:)` builds a self-contained counterexample and `replay()` runs it through `ModelRuntime`. Solver backends do not accept guarded models yet. [Guarded semantics](../../../docs/SEMANTICS.md) · [VungIR](../../../Sources/VungIR/README.md) · [VungLaws](../../../Sources/VungLaws/README.md)

## Legacy finite tables

The rest of this guide covers the legacy finite table, which is pending removal. The example needs the root package's `VungModalExample` product.

```swift
import VungExplorer
import VungModalExample

let result = try Explorer.check(
    ModalExample.model(), projections: ModalExample.projections,
    law: ModalLaws.reversal, maxDepth: 32, maxStates: 10_000
)
print(result.status.rawValue, result.visitedStates, result.checkedTransitions)
```

The baseline prints `EXHAUSTIVE 6 18`. The search checks the initial state and walks actions in declared order. A refutation carries the action sequence and violating state. Truncation by depth yields `BOUNDED` and truncation by state budget yields `UNKNOWN`.

Use `Explorer.checkRecovery(_:law:maxStates:)` for a finite existential recovery requirement. It closes the reachable graph, then checks which source states can reach a goal. A refutation identifies a trapped source and a trace to it. An exhausted budget or absence of any reachable source yields `UNKNOWN`. [Checkout recovery example](../../../Examples/Workbench/Model/README.md)

For projected models, `ProjectedModel` carries the domains, table and fields. Use `CanonicalIR.encode` for stable bytes. Given a refuted result, construct a `Counterexample(model:law:assumptions:result:)` to replay the violated law through the runtime. The CLI can export the model and persist the witness. [CLI usage](../VungCLI/README.md) · [Canonical IR](../../../docs/IR.md) · [Cache keys](../../../docs/CACHING_AND_COMPOSITION.md)
