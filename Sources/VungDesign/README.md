# VungDesign

Check the primary text contrast and share the same control dimensions across views. Add the independent `VungDesign` product for platform-neutral sRGB colors, luminance, spacing and interaction tokens.

```swift
import VungDesign

let text = VungDesignTokens.onPrimary.luminance
let fill = VungDesignTokens.primary.luminance
let ratio = text.contrast(against: fill)
precondition(ratio >= VungDesignTokens.contrastMinimum)
let minimumHitSize = VungDesignTokens.minimumTarget  // 44 logical points
```

Construct custom colors with `SRGBColor(red:green:blue:)` using finite components between zero and one. Invalid inputs return `nil`. The ratio describes that color pair. The Workbench measures native control size and enabled state separately. [SwiftUI controls](../VungSwiftUI/README.md) · [Workbench requirements](../../Examples/Workbench/SPEC.md)
