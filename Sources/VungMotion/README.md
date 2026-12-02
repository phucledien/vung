# VungMotion

An interrupted segment should start its next segment at the current sampled position. Add the independent `VungMotion` product and supply timestamps on one time scale. This example reverses a two-second motion at its midpoint.

```swift
import VungMotion

let zero = UnitProgress(0)!
let one = UnitProgress(1)!
let opening = InterruptibleMotion(start: zero, target: one, startedAt: 10, duration: 2)!
let closing = opening.retarget(to: zero, at: 11, fullDuration: 2)!
precondition(closing.start.value == 0.5 && closing.duration == 1)
precondition(closing.sample(at: 12) == zero)
```

`UnitProgress` accepts finite values in 0…1. `InterruptibleMotion` uses binary64 interpolation. A duration of zero returns the target immediately, which the Workbench uses for Reduce Motion.

For integral endpoints, `ExactLinearMotion.sample(from:to:at:)` accepts coordinates from −1,000,000 to 1,000,000 and a `MotionFraction` from 0 to 1,000 thousandths. Keep the returned numerator and denominator for exact comparisons. Convert with `logicalPoints` for display. Continuous mathematical bounds have separate backend obligations and assumptions. [Panel composition](../Vung/README.md) · [Workbench timeline](../../Examples/Workbench/App/Sources/MotionView.swift) · [Primitive proofs](../../Tools/Sources/VungSMT/README.md)
