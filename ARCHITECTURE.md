# Architecture

## Decision: model-first, law-first

Requirements become independently reviewable laws. A Swift-facing builder will
produce a typed, executable intermediate representation (IR). Verification and
runtime execution consume that representation. The MVP does **not** translate
arbitrary Swift, SwiftUI view bodies, closures, or third-party libraries to Lean.

The executable IR contains a validated finite transition table and typed
projection expressions. Independent laws read modeled state, fields, edges or
fixed-action paths. The model and explorer share `FiniteModel.step` and the
projection interpreter. Both interpreters and the compiler remain in the
trusted base.

```mermaid
flowchart TD
    R[Human requirements] --> L[Independent laws]
    M[Typed executable model IR] --> RT[Swift runtime]
    M --> V[Development verification tools]
    L --> V
    RT --> UI[SwiftUI adapter]
    V --> E[Explorer]
    V --> Z[Z3 adapter]
    V --> P[Lean adapter]
    UI --> N[Native conformance tests]
    E --> REP[Scoped evidence report]
    Z --> REP
    P --> REP
    N --> REP
```

Solid edges describe currently implemented integration. Native conformance
runs separately from CLI model checks.

## Products and dependency direction

| Product / target | Dependencies | Current responsibility |
| --- | --- | --- |
| VungCore | Swift standard library | Typed table, projections, validation |
| VungLogic | Core | State, edge and fixed-action path laws |
| VungLayout | None | Finite Double rectangles and checked Int64 rectangles |
| VungFlow | Core | Zero-or-one destination value (Core reserved for future IR) |
| VungMotion | None | Validated progress, timestamped retargeting and exact linear samples |
| VungRuntime | Core | Sequential execution and state ownership |
| VungConcurrency | Swift standard library | Single active request and generation checks |
| VungDesign | System math library | Design tokens and sRGB contrast |
| VungSwiftUI | Core, Runtime, Design | Main-actor observable store and controls |
| Vung | Core, Layout, Motion | Checked motion and containment composition |
| VungModalExample | Core, Logic, Layout, Flow, Motion | Example composition, not required by consumers |
| VungWorkbenchExample | Core, Logic, Concurrency | Checkout transition table, callback generations and independent laws |
| Tools/VungVerification | None | Evidence vocabulary |
| Tools/VungExplorer | Verification, Core, Logic, Runtime | Finite exploration, canonical export, and runtime replay |
| Tools/VungLean / VungSMT | Verification | Bounded subprocesses for finite certificates and primitive proof artifacts |
| Tools/VungCLI | Explorer, backends, Verification, examples | Per-law JSON, interchange reports, recovery checks and replay |

Package dependencies are one-way: Tools and example App depend on the root;
the root never depends on either. No solver, process launcher, network client,
or proof search belongs in production products. The root package publishes
individually selectable products and the `Vung` umbrella under one revision.

## Intended execution path

1. Build and validate typed IR. Invalid or unsupported constructs fail explicitly.
2. Review laws against product intent, separately from model implementation.
3. Derive proof obligations with assumptions and dependencies.
4. Route supported obligations to explorer / SMT / Lean with explicit resource limits.
5. Report per-law evidence, including limitations, counterexamples and artifact identity.
6. Execute that same model through a small runtime and platform adapters.
7. Test native observations against model projections on a declared device/OS matrix.

The modal and checkout exercise finite verification. The native Workbench and geometry tests exercise the runtime and platform adapters.

## Scaling and composition

Finite explorer reports are content-addressed by model, law, assumptions,
semantics, and bounds. An obligation graph drives dependency checks and
invalidation. Proof backends rerun with a bounded process and emit their inputs
for audit. See [caching and composition](docs/CACHING_AND_COMPOSITION.md).

Motion and layout compose when endpoint rectangles fit and retain their
dimensions. `ContainedPanelMotion` discharges those conditions in Swift.
The exact primitive proof and native render checks each retain their own scope.

## Runtime strategy and non-goals

Interpret first. Add specialized evaluators or code generation only after a
differential conformance harness exists. No performance or 120 FPS claim is made.
Future effects must be explicit requests/results at the model boundary; actor
scheduling, network ordering and clocks are not implicitly pure or deterministic.
General Swift translation, arbitrary recursive programs, spring proofs, concurrent
task verification, custom rendering engines and app-wide correctness are out of
scope for the first milestones.
