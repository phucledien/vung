# VungReadmeAssets

Regenerate the verification walkthrough on macOS with Swift and AppKit. From the repository root, pass an output directory to the executable. This command writes a preview under `.build`.

```sh
swift run --package-path scripts/ReadmeAssets VungReadmeAssets .build/walkthrough
```

For the quick start GIF, run the QuickStart example first so its model and laws exist as JSON, then pass them in. `QuickStart.swift` checks the three laws, deletes one update from the `lock` rule, checks again, replays the counterexample through the runtime, and draws what it found.

```sh
swift run --package-path Examples/QuickStart
swift run --package-path scripts/ReadmeAssets VungReadmeAssets quick-start login.model.json login.laws.json .build/walkthrough
```

`Evidence.swift` checks the original and mutated validity law, replays model actions, and records layout, route and progress samples. `main.swift` renders the overview and domain PNGs and assembles the animated GIF. Compare `verification-evidence.json` with the figures. To update the checked-in generated files, use `assets` as the output directory. [Asset inventory](../../../../assets/README.md) · [Walkthrough](../../../../Examples/Modal/Model/README.md)
