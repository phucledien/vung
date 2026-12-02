# VungReadmeAssets

Regenerate the verification walkthrough on macOS with Swift and AppKit. From the repository root, pass an output directory to the executable. This command writes a preview under `.build`.

```sh
swift run --package-path scripts/ReadmeAssets VungReadmeAssets .build/walkthrough
```

`Evidence.swift` checks the original and mutated validity law, replays model actions, and records layout, route and progress samples. `main.swift` renders the overview and domain PNGs and assembles the animated GIF. Compare `verification-evidence.json` with the figures. To update the checked-in generated files, use `assets` as the output directory. [Asset inventory](../../../../assets/README.md) · [Walkthrough](../../../../Examples/Modal/Model/README.md)
