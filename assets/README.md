# README visual assets

- `logo.svg`: original V/check monogram, editable vector.
- `hero.svg`: wordmark and project introduction.
- `architecture.svg`: current shared-model architecture with planned backends marked.
- `modal-demo.gif`: illustrative rendering of actual executable modal state/projection data.
- `modal-demo-preview.png`: a static GIF frame for preview and reduced-motion viewing.
- `modal-trace.json`: the exact runtime states/actions used by the GIF.

The GIF is **not a SwiftUI screen recording**, continuous animation proof or native
conformance result. Frame timing is for presentation only; the model uses manual
ticks. It illustrates presentation, interruption, reversal and dismissal.

Regenerate the GIF, static preview and trace on macOS using only system frameworks:

```sh
swift run --package-path scripts/ReadmeAssets VungReadmeAssets assets
```

The renderer imports the real `VungModalExample` and `VungRuntime` products.
Do not duplicate transitions in the artwork. SVGs are hand-authored vectors.
All repository assets are covered by the root MIT license.
