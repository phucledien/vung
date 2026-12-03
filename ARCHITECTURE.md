# Architecture

## Decision: model-first, law-first

Requirements become independently reviewable laws. A Swift-facing builder will
produce a typed, executable intermediate representation (IR). Verification and
runtime execution consume that representation. The MVP does **not** translate
arbitrary Swift, SwiftUI view bodies, closures, or third-party libraries to Lean.

Two executable representations exist during migration.

- **`guarded-v1` (target).** `VungIR.ModelSpec` holds typed state fields, events
  with typed parameters, guarded rules with simultaneous updates, and typed
  effects. Guards, updates and laws are expression trees with a canonical JSON
  form. `ModelRuntime` and `ModelExplorer` both call `Model.dispatch`. The
  checkout is written this way and checked, but no app executes it yet.
- **`finite-table-v0` / `finite-projections-v1` (legacy, pending removal).**
  `VungCore.FiniteModel` is a validated state × action table with implicit
  stutter, plus typed projection expressions. It has no fields, guards, event
  parameters or effects. The legacy checkout table is enumerated from a
  hand-written Swift `switch`, and its laws are Swift `filter` closures turned
  into state sets, so that example is not expressed in IR. `Machine` and
  `Explorer` share `FiniteModel.step` and the projection interpreter. The
  Workbench app, the modal, the cache, interchange reports and both proof
  backends still use this representation.

In both cases the interpreter, the explorer and the Swift compiler remain in
the trusted base.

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

The diagram shows the intended shape. Every edge exists for the legacy finite
table. For `guarded-v1` the model reaches the explorer and `ModelRuntime`, but
not yet the SwiftUI adapter, Z3 or Lean. Z3 and Lean receive a closure
certificate computed by the Swift explorer, not the model and law themselves.
Native conformance runs separately from CLI model checks.

## Products and dependency direction

| Product / target | Dependencies | Current responsibility |
| --- | --- | --- |
| VungCore | Swift standard library | Legacy typed table, projections, validation |
| VungIR | Swift standard library | Guarded model as data: sorts, expressions, validation, `Model.dispatch` |
| VungLaws | IR | Invariant, pre/post and existential reachability laws over model fields |
| VungLogic | Core | Legacy state, edge and fixed-action path laws |
| VungLayout | None | Finite Double rectangles and checked Int64 rectangles |
| VungFlow | Core | Zero-or-one destination value (Core reserved for future IR) |
| VungMotion | None | Validated progress, timestamped retargeting and exact linear samples |
| VungRuntime | Core, IR | Sequential execution and state ownership: `ModelRuntime` for guarded models, `Machine` for the legacy table |
| VungConcurrency | Swift standard library | Single active request and generation checks |
| VungDesign | System math library | Design tokens and sRGB contrast |
| VungSwiftUI | Core, Runtime, Design | Main-actor observable store and controls. Binds `Machine` only |
| Vung | Core, Layout, Motion | Checked motion and containment composition. The umbrella product also ships IR and Laws |
| VungModalExample | Core, Logic, Layout, Flow, Motion | Example composition, not required by consumers |
| VungWorkbenchExample | Core, Logic, Concurrency, IR, Laws | Guarded checkout model and laws, plus the legacy checkout table and its laws |
| Tools/VungVerification | None | Evidence vocabulary |
| Tools/VungExplorer | Verification, Core, Logic, IR, Laws, Runtime | `ModelExplorer` and `ModelWitness` for guarded models. Legacy finite exploration, certificates, cache, canonical export and runtime replay |
| Tools/VungLean / VungSMT | Verification | Bounded subprocesses for legacy finite certificates and primitive proof artifacts. No lowering from IR |
| Tools/VungCLI | Explorer, backends, Verification, Core, Logic, IR, Laws, examples | Per-law JSON and replay for both semantics. Interchange reports, cache, audit and recovery for the legacy suites |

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

Today steps 1, 2 and 5 work for `guarded-v1` with the explorer as the only
engine. Step 3 does not exist as a general mechanism: the only derived
obligations are the legacy closure certificates and two hand-written primitive
theorems. Steps 6 and 7 run on the legacy table: the native Workbench and the
modal geometry tests exercise `Machine` and the platform adapters, not the
guarded model.

## Differences from the handover architecture

Compared with the [proposed package graph](docs/handover/01-architecture.md):

- **VungCore** was meant to hold stable IDs, errors and source locations, with
  IR depending on it. Here Core is the legacy finite table and VungIR has no
  dependencies. There is no source-location type.
- **Domain products** (Logic, Flow, Layout, Motion, Concurrency) were meant to
  build on IR, Runtime and Laws. Here they are standalone Swift helpers. None
  of them produces IR nodes or laws, so their behavior is not part of any
  verified model.
- **VungSwiftUI** was meant to depend on Runtime, Layout, Flow and Motion and
  bind a verified model. Here it depends on Core, Runtime and Design and binds
  the legacy `Machine`.
- **VungDesign** is not in the handover.
- **VungSMT and VungLean** were meant to depend on IR and Laws and lower them.
  Here they depend only on VungVerification and receive a certificate or a
  fixed primitive.
- **VungVerify** (obligation planner, cache, composition, policy) does not
  exist. The cache lives in VungExplorer and the planning in VungCLI.
- **VungAppKit and VungServer** are not started.
- **Repository layout.** There is no `Proofs/` Lake project, no `Specs/`
  manifest and no `Fixtures/` tree. Lean sources are generated per run.
  Examples are Modal and Workbench, not CheckoutIOS, WorkspaceMac and
  ReservationServer. One CI workflow replaces the three proposed.
- **Runtime manifest.** Nothing compares a model digest against a build
  manifest at launch, and `ModelRuntime` records no trace.

The order of removal and the open tickets are in the [plan](PLAN.md).

## Scaling and composition

Legacy finite explorer reports are content-addressed by model, law, assumptions,
semantics, and bounds. Guarded models have no cache yet. An obligation graph drives dependency checks and
invalidation. Proof backends rerun with a bounded process and emit their inputs
for audit. See [caching and composition](docs/CACHING_AND_COMPOSITION.md).

Motion and layout compose when endpoint rectangles fit and retain their
dimensions. `ContainedPanelMotion` discharges those conditions in Swift.
The exact primitive proof and native render checks each retain their own scope.

## Runtime strategy and non-goals

Interpret first. Add specialized evaluators or code generation only after a
differential conformance harness exists. No performance or 120 FPS claim is made.
In `guarded-v1` an accepted step returns its effect requests as data; no effect
driver runs them yet. Effects must stay explicit requests/results at the model boundary; actor
scheduling, network ordering and clocks are not implicitly pure or deterministic.
General Swift translation, arbitrary recursive programs, spring proofs, concurrent
task verification, custom rendering engines and app-wide correctness are out of
scope for the first milestones.
