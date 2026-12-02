# README visual assets

- `logo.svg`: original V/check monogram, editable vector.
- `hero.svg`: wordmark and project introduction.
- `architecture.svg`: current shared-model architecture with planned backends marked.
- `modal-demo.gif`: the verification walkthrough for Logic, UI / Layout, Flow, and Motion.
- `modal-demo-preview.png`: the static overview frame.
- `verification-evidence.json`: explorer results, sampled checks, and the replay before and after the injected fault.

The renderer runs the finite explorer against the original and mutated transition
tables. Its layout, route, and progress checks use a finite trace from the runtime.
The geometry illustration uses logical points from the model. Frame timing is
for reading the report. Native testing and continuous motion are separate work.

Regenerate the GIF, static preview, and evidence on macOS using Swift and system frameworks:

```sh
swift run --package-path scripts/ReadmeAssets VungReadmeAssets assets
```

The renderer uses `VungModalExample`, `VungRuntime`, and the development-only
`VungExplorer` product. SVGs are hand-authored vectors. The root MIT license
covers all repository assets.
