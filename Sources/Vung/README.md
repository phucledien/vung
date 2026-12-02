# Vung

Keep a fixed-size panel inside a viewport as it moves between two positions. The `Vung` product bundles the production modules and adds `ContainedPanelMotion`, which combines checked integral rectangles with exact motion samples. Import each module that declares a type you use.

```swift
import Vung
import VungLayout
import VungMotion

guard let viewport = IntegralRect(x: 0, y: 0, width: 320, height: 640),
      let start = IntegralRect(x: 20, y: 400, width: 280, height: 240),
      let end = IntegralRect(x: 20, y: 200, width: 280, height: 240),
      let motion = ContainedPanelMotion(viewport: viewport, from: start, to: end),
      let halfway = MotionFraction(500) else {
    fatalError("Invalid panel geometry or sample fraction.")
}

let panel = motion.sample(at: halfway)
print(panel.x.logicalPoints, panel.y.logicalPoints)
```

The midpoint prints `20.0 300.0`. Construction requires both endpoint rectangles to fit, sizes to match, and each origin to fall within the motion endpoint limit. Samples preserve width and height. Use individual products when a target only needs one domain. [Rectangle operations](../VungLayout/README.md) · [Motion arithmetic](../VungMotion/README.md) · [Exact layout inspector](../../Examples/Workbench/App/Sources/MotionView.swift)
