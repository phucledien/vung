# Vung Workbench

Open `App/VungWorkbench.xcodeproj` in Xcode. Choose `VungWorkbench_iOS` for an iPhone or iPad
simulator, or `VungWorkbench_macOS` for My Mac. Use Product > Run. The checked-in
project can be regenerated with `xcodegen generate --spec App/project.yml` from
this directory.

- **Checkout** uses `ModelStore`, a finite route model and request generations.
  Try cancelling attempt 1, retrying, and returning the old success.
- **Motion** uses a reversible timestamped segment and obeys Reduce Motion.
  The separate exact layout card lets you inspect thousandth-point samples.
- **Components** shares the same button style and card used in the other
  examples. Toggle editing to inspect disabled behavior.

```sh
swift run --package-path Tools vung check checkout --all
swift run --package-path Tools vung prove primitives --backend z3
```

Run these commands from the repository root. The app uses simulated payments and
keeps its data in memory. [Model usage and retry example](Model/README.md) ·
[View source guide](App/Sources/README.md) · [Example specification](SPEC.md) ·
[Validation record](../../docs/VALIDATION.md)
