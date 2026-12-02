# VungModalExample

An interruptible modal must keep its route while visible or moving, disable panel input during a transition, and preserve sampled progress on reversal. Add the root package's `VungModalExample` product to use its finite model and independent laws. The native demo and the development CLI use this same table and its projections.

```swift
import VungModalExample

let model = try ModalExample.model()
let opening = try model.step(from: model.initial, action: .present)
let halfway = try model.step(from: opening, action: .tick)
let closing = try model.step(from: halfway, action: .dismiss)
let snapshot = ModalExample.observe(closing)
precondition(snapshot.progress?.value == 0.5 && !snapshot.canInteract)
precondition(snapshot.route.destination == .modal)
```

From the repository root, run `swift run --package-path Tools vung check modal --all` for all six laws. Read the requirements, including the two-tick completion law and its conditions, in the specification. [Law ledger](../SPEC.md) · [Executable laws](ModalLaws.swift) · [Run the native demo](../App/Sources/VungModalDemo/README.md)

## Illustrated walkthrough

Follow the same reversal through the four views below. [Animated walkthrough](../../../assets/modal-demo.gif) · [Static overview](../../../assets/modal-demo-preview.png)

**Logic.** The baseline closes six reachable states and 18 action edges. Change the dismissal edge at `openingHalf` to reach `invalid` and the shortest witness is `present → tick → dismiss`.

![Baseline and mutated dismissal edges](../../../assets/example-logic.png)

**Layout.** The 280-point panel at x = 20 fits in a 320-point viewport. Shift it 40 points to the right and it extends 20 points beyond the viewport.

![Original and shifted panel rectangles](../../../assets/example-layout.png)

**Flow.** The modal route stays active through the illustrated reversal and clears when the model returns to `hidden`.

![Route through opening, reversal and dismissal](../../../assets/example-flow.png)

**Motion.** Dismiss at progress 0.5, then present again. Both reversals preserve the halfway sample. The following tick advances to 1.

![Progress samples across two reversals](../../../assets/example-motion.png)

The illustrated layout, route and motion observations use one runtime trace. The CLI independently evaluates each declared law across the finite graph. [Generated observations](../../../assets/verification-evidence.json) · [Regenerate the figures](../../../assets/README.md)
