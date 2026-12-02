# VungSwiftUI

Drive views from the model's state and send user input back as actions. Add the `VungSwiftUI` product to a SwiftUI target on macOS 14+ or iOS 17+. Create a `ModelStore(model:)` on the main actor, retain it with `@StateObject`, and call `try store.send(action)` from the view. Render the published `store.state`. The modal demo shows store initialization and error handling. [Demo source](../../Examples/Modal/App/Sources/VungModalDemo/main.swift)

Use `VungCard` and `VungButtonStyle` to apply shared tokens to controls. The primary button style sets a minimum 44-point frame in each dimension and reads the SwiftUI enabled environment.

```swift
import SwiftUI
import VungSwiftUI

struct ReviewOrderCard: View {
    let canReview: Bool
    let onReview: () -> Void

    var body: some View {
        VungCard {
            Button("Review order", action: onReview)
                .buttonStyle(VungButtonStyle())
                .disabled(!canReview)
        }
    }
}
```

Use `VungButtonStyle(.secondary)` for the secondary appearance. Native geometry, accessibility and input delivery require observations on the declared platform. [Workbench gallery](../../Examples/Workbench/App/Sources/ComponentView.swift) · [Native conformance](../../docs/NATIVE_CONFORMANCE.md)
