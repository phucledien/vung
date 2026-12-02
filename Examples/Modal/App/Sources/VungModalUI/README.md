# VungModalUI

Render the sampled modal and observe its frame in local viewport coordinates. Inside the macOS demo package, initialize `ModalViewport(state:size:dismiss:panelFrameChanged:)` with a state from the model and a dismissal callback that sends `.dismiss`.

```swift
import SwiftUI
import VungModalUI

let visiblePanel = ModalViewport(state: .visible, dismiss: {}) { frame in
    print(frame)
}
```

The default viewport is 320 × 640 logical points. Passing a larger `size` changes the host frame. Panel geometry still comes from the fixed model projections. The optional geometry callback fires on observed frame changes. Hidden states have no displayed panel.

Run `swift test --package-path Examples/Modal/App` from the repository root on macOS. The harness compares native frames with model projections at two host sizes using a 0.5-point tolerance. [Hosting test](../../Tests/VungModalNativeTests/ModalViewportTests.swift) · [Native conformance](../../../../../docs/NATIVE_CONFORMANCE.md)
