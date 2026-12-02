# VungLayout

Check whether an axis-aligned rectangle fits in a declared viewport, including when their edges coincide. Add the independent `VungLayout` product. Use `IntegralRect` for checked integer geometry and `Rect` for finite `Double` logical points.

```swift
import VungLayout

let viewport = IntegralRect(x: 0, y: 0, width: 320, height: 640)!
let button = IntegralRect(x: 276, y: 40, width: 44, height: 44)!
let shifted = IntegralRect(x: 280, y: 40, width: 44, height: 44)!
precondition(viewport.contains(button))
precondition(!viewport.contains(shifted))
```

Both constructors return `nil` for a negative size. `IntegralRect` also rejects overflow of either maximum extent. `Rect` rejects nonfinite coordinates, dimensions and extents. Unwrap values from external input before performing geometry checks. To check a translating panel, pair two contained rectangles of equal dimensions with the motion primitive. [Contained panel example](../Vung/README.md) · [Measuring native geometry](../../docs/NATIVE_CONFORMANCE.md)
