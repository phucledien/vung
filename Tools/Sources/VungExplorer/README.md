# VungExplorer

Check a law from the initial state across the reachable graph. The `VungExplorer` library product belongs to the separate `Tools` package. Add it to a development target. The example below also needs the root package's `VungModalExample` product.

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
