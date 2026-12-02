# VungModalDemo

Run the manual-tick SwiftUI demo from the repository root in a macOS desktop session.

```sh
swift run --package-path Examples/Modal/App VungModalDemo
```

Click **Present**, **Tick**, then **Dismiss / reverse**. The state label changes to `closingHalf` and the panel stays at its midpoint. Click **Present** again to reverse at the same sample, then **Tick** to finish opening. Only the `visible` panel accepts its own Dismiss button. The buttons outside the viewport let you inject actions at every phase.

The app owns a `ModelStore`, sends explicit actions, and passes state to the viewport. Run `swift test --package-path Examples/Modal/App` on macOS for the AppKit geometry checks. [Viewport guide](../VungModalUI/README.md) · [Modal laws](../../../SPEC.md)
