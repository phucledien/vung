# QuickStart

A sign-in screen that locks after three failed attempts, in one file. It declares the model and three laws, drives the model through `ModelRuntime`, and writes both as JSON for the checker. Run from the repository root.

```sh
swift run --package-path Examples/QuickStart
swift run --package-path Tools vung check-model login.model.json login.laws.json --all
```

Each law reports `EXHAUSTIVE` over 8 reachable states and 9 accepted transitions. To see a failure, delete `"failures": failures + 1` from the `lock` rule in [main.swift](main.swift) and run both commands again: `login.lockout` is `REFUTED` after three failed sign-ins. [Walkthrough](../../../../README.md#quick-start) · [Model guide](../../../../Sources/VungIR/README.md) · [Law guide](../../../../Sources/VungLaws/README.md)
