# Architecture

## Decision: model-first, law-first

Requirements become independently reviewable laws. A Swift-facing builder will
produce a typed, executable intermediate representation (IR). Verification and
runtime execution consume that representation. The MVP does **not** translate
arbitrary Swift, SwiftUI view bodies, closures, or third-party libraries to Lean.

Today the IR is intentionally only `FiniteModel<State, Action>`: a validated,
closed transition table. Laws use an inspectable finite-state predicate AST.
Both the runtime and explorer call `FiniteModel.step`. This removes a duplicate
application reducer, but leaves the interpreter and compiler in the trust base.

```mermaid
flowchart TD
    R[Human requirements] --> L[Independent laws]
    M[Typed executable model IR] --> RT[Swift runtime]
    M --> V[Development verification tools]
    L --> V
    RT --> UI[SwiftUI adapter]
    V --> E[Explorer]
    V -. planned .-> Z[Z3 adapter]
    V -. planned .-> P[Lean adapter]
    UI --> N[Native conformance tests]
    E --> REP[Scoped evidence report]
    N --> REP
```

Solid edges describe the starter's integration. Native tests currently cover
adapter replay and root hosting only. They do not produce the CLI's model report.
Dashed edges are future implementations.

## Products and dependency direction

| Product / target | Dependencies | Current responsibility |
| --- | --- | --- |
| VungCore | Swift standard library | Typed table, validation, semantics version |
| VungLogic | Core | Boolean combinations of finite-state membership laws |
| VungLayout | None | Finite Double rectangles and containment |
| VungFlow | Core | Zero-or-one destination value (Core reserved for future IR) |
| VungMotion | None | Validated progress and sampled linear interpolation |
| VungRuntime | Core | Sequential execution and state ownership |
| VungSwiftUI | Core, Runtime | Main-actor observable store |
| VungModalExample | Core, Logic, Layout, Flow, Motion | Example composition, not required by consumers |
| Tools/VungVerification | None | Evidence vocabulary |
| Tools/VungExplorer | Verification, Core, Logic | Finite reachable-state invariant checking |
| Tools/VungLean / VungSMT | Verification | Explicit unsupported capability stubs |
| Tools/VungCLI | Explorer, backends, Verification, example | One JSON modal check command |

Package dependencies are one-way: Tools and example App depend on the root;
the root never depends on either. No solver, process launcher, network client,
or proof search belongs in production products. Selectable products are not yet
separately released packages. An umbrella and concurrency module are deferred.

## Intended execution path

1. Build and validate typed IR. Invalid or unsupported constructs fail explicitly.
2. Review laws against product intent, separately from model implementation.
3. Derive proof obligations with assumptions and dependencies.
4. Route supported obligations to explorer / SMT / Lean with explicit resource limits.
5. Report per-law evidence, including limitations, counterexamples and artifact identity.
6. Execute that same model through a small runtime and platform adapters.
7. Test native observations against model projections on a declared device/OS matrix.

Only steps 1, a finite subset of 2–5, and starter versions of 6–7 exist today.

## Scaling design (not implemented)

Build an obligation dependency graph, cache content-addressed evidence, and
recheck only the affected closure. Compose contracts rather than unfolding every
primitive. Cache keys must include semantics, laws, assumptions, backend versions,
options, bounds, proof artifacts and transitive contracts. See
[caching and composition](docs/CACHING_AND_COMPOSITION.md).

Verified primitives are a future library outcome, not a label for current code.
A reusable theorem must state its numeric model and preconditions. Every use
discharges those preconditions, and cross-domain laws remain separate obligations.

## Runtime strategy and non-goals

Interpret first. Add specialized evaluators or code generation only after a
differential conformance harness exists. No performance or 120 FPS claim is made.
Future effects must be explicit requests/results at the model boundary; actor
scheduling, network ordering and clocks are not implicitly pure or deterministic.
General Swift translation, arbitrary recursive programs, spring proofs, concurrent
task verification, custom rendering engines and app-wide correctness are out of
scope for the first milestones.
