# Workbench views

Open the project from the repository root and run `VungWorkbench_macOS` on My Mac or `VungWorkbench_iOS` on a supported simulator.

```sh
open Examples/Workbench/App/VungWorkbench.xcodeproj
```

| View | Try it | What the view consumes |
| --- | --- | --- |
| [Checkout](CheckoutView.swift) | Submit an order, cancel, retry and deliver the old response | `ModelStore` over the checkout model and explicit response events |
| [Motion](MotionView.swift) | Reverse a moving panel and change the exact sample fraction | Timestamped `InterruptibleMotion` and a separate `ContainedPanelMotion` inspector |
| [Components](ComponentView.swift) | Disable editing and inspect the Save control | `VungCard`, `VungButtonStyle` and design tokens |

Run the UI test action for the selected scheme to exercise native input and accessibility observations. The finite model checks run separately from the CLI. [Workbench guide](../../README.md) · [Checkout model](../../Model/README.md) · [Native observations](../../../../docs/NATIVE_CONFORMANCE.md)
