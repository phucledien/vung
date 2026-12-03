# README visual assets

- `logo.svg`: original V/check monogram, editable vector.
- `hero.svg`: wordmark and project introduction.
- `architecture.svg`: model and laws into the typed IR, then verification and runtime. Planned parts are amber or dashed.
- `boundary.svg`: unrestricted Swift around the verified boundary and core. Layout and Motion are drawn as planned.
- `quick-start.gif`: the quick start in three scenes, drawn from explorer results for the QuickStart example.
- `modal-demo.gif`: the verification walkthrough for Logic, UI / Layout, Flow, and Motion.
- `modal-demo-preview.png`: the static overview frame.
- `example-logic.png`: the original dismiss path and the injected edge to an invalid state.
- `example-layout.png`: the original panel and a shifted panel crossing the viewport edge.
- `example-flow.png`: modal route snapshots from opening through reversal to dismissal.
- `example-motion.png`: sampled progress through two consecutive reversals.
- `verification-evidence.json`: explorer results, sampled checks, the layout fault, and the replay before and after the injected logic fault.

The renderer runs the finite explorer against the original and mutated transition
tables. Its layout, route, and progress checks use a finite trace from the runtime.
The layout example also checks a 40 point horizontal shift using the same model
containment function. Frame timing is for reading the graphics. Native testing
and continuous motion are separate work.

Regenerate the GIF, static examples, and evidence on macOS using Swift and system frameworks:

```sh
swift run --package-path scripts/ReadmeAssets VungReadmeAssets assets
```

Regenerate the quick start GIF from the example's own output:

```sh
swift run --package-path Examples/QuickStart
swift run --package-path scripts/ReadmeAssets VungReadmeAssets quick-start login.model.json login.laws.json assets
```

The renderer uses `VungModalExample`, `VungRuntime`, and the development-only
`VungExplorer` product. SVGs are hand-authored vectors. The root MIT license
covers all repository assets. [Renderer usage](../scripts/ReadmeAssets/Sources/VungReadmeAssets/README.md)
