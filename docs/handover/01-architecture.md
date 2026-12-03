# 01 · Architecture and package graph

> Imported from the Vung design handover v0.1 (written 2026-12-02, before the implementation). It is the
> proposed design and the reference for what "the plan" means. Diagrams and links to files outside this repository
> are omitted. For what is actually built, read [the comparison](../HANDOVER.md).

## 1. Principles and guarantee surface
Vung owns the semantics of a small executable language rather than parsing arbitrary Swift. The Swift authoring DSL constructs typed nodes; the verifier and interpreter consume the same immutable, versioned graph. An independent law manifest states what is required. The application shell cannot mutate verified state except through dispatch. A solver checks a representation, not the OS; the runtime interpreter, backend translation, checked proofs and adapters are distinct assurance boundaries.


### Dependency direction
`A → B` means A imports B. Runtime layers must not import CLI/solver/SwiftSyntax. Product selection is opt-in; only an integration target imports multiple domains. Package resolution may fetch dev dependencies in a monorepo; packaging must verify they do not link into app artifacts. If toolchain dependencies become burdensome, split a tools package later, retaining IR schema compatibility.

| SwiftPM product/target | Direct dependencies | Public responsibility |
|---|---|---|
| VungCore | none | stable IDs, error, source location, canonical value/types |
| VungIR | Core | typed expression, transition, event, effect and declaration IR; validate/canonicalize |
| VungLaws | IR | separate property DSL, assumptions and evidence policy |
| VungRuntime | IR | pure evaluator + actor-safe dispatcher/effect protocol |
| VungLogic | IR, Runtime, Laws | numeric and collection primitives, reusable contracts |
| VungFlow | IR, Runtime, Laws | route/stack machine, reachability/temporal properties |
| VungLayout | IR, Laws | exact geometry algebra, controlled layout evaluator, environments |
| VungMotion | IR, Laws | curve evaluators, temporal transitions and interruption contracts |
| VungConcurrency | IR, Runtime, Laws | effect registry, scheduler abstraction and stale-event policies |
| VungSwiftUI | Runtime, Layout, Flow, Motion | model-backed view binding + observe/controlled adapters (Apple only) |
| VungAppKit (later) | Runtime, Layout, Motion | window, focus, accessibility adapters |
| VungServer (later) | Runtime, Concurrency | effect routing, transactions/idempotency contracts; optional integration |
| Vung | selected domain products | umbrella convenience facade, no solver |
| VungExplorer (dev) | IR, Laws | explicit finite exploration and temporal analysis |
| VungSMT (dev) | IR, Laws | sound subset to SMT-LIB, evidence/witness handling |
| VungLean (dev) | IR, Laws | Lean exporter, proof checker and audit |
| VungVerify (dev) | all enabled engines | obligation planner, cache, composition, policy |
| VungCLI (dev) | Verify | executable, reports, replay, diagnostics |


### Suggested repo tree
```text
Package.swift
Sources/{VungCore,VungIR,VungLaws,VungRuntime,VungLogic,VungFlow,VungLayout,VungMotion,VungConcurrency,VungSwiftUI,Vung}/
Tools/{VungExplorer,VungSMT,VungLean,VungVerify,VungCLI}/
Proofs/{lakefile.lean,lean-toolchain,Vung/Primitives/,Generated/,UserProofs/}
Tests/{IRTests,RuntimeTests,ExplorerTests,SMTTests,LeanTests,ConformanceTests,CacheTests}/
Examples/{CheckoutIOS,WorkspaceMac,ReservationServer}/
Specs/{approved/,manifest.json}
Fixtures/{models,laws,traces,reports,mutations}/
Benchmarks/{Models,Runner,baselines,results}/
Docs/{ADRs,Semantics,API,Limitations}/
.github/workflows/{runtime.yml,verification.yml,apple-conformance.yml}
AGENTS.md README.md PLAN.md
```

### Authoring API contracts (sketch)
- `Expr<T>` wraps an AST with a runtime sort witness; no public initializer for unvalidated AST. `StateKey<T>` has stable identity and type. `EventKey<P>` includes parameter schema. No arbitrary closure executed as symbolic logic. Result builders accept restricted node values and generate IR; Swift closures may construct nodes but not smuggle concrete state or I/O.
- `ModelBuilder` returns immutable `ValidatedModel`. `LawSet` refers to stable IDs, not internal array offsets. Effect payloads are typed value records. `Runtime` owns state, dispatches atomically, returns `DispatchResult`, records trace, hands effects to adapter.
- `Backend` accepts immutable `Obligation` + budget + dependency digests, returns evidence with scope, backend version, elapsed, metrics and optional witness. Capabilities negotiated before lowering. Unknown constructs never silently replaced with unconstrained or guessed semantics.
- `Verifier` resolves dependency DAG, discharges local proof obligations and validates composition. `Policy` decides acceptance independent of engine status.

## 2. Runtime and build pipeline
At build time, export and normalize DSL into canonical IR, validate model and laws, calculate semantic hash, build obligations, invoke appropriate engine, validate proof or witness, publish report/cache. At runtime load the same canonical IR or construct exact same graph and compare digest against signed/embedded build manifest; interpreter evaluates guards and assignments. Use `@MainActor` or serial actor for state ownership; all external task completions enter dispatch through a queue. No solver is required in production. UI renders read-only projection and emits event IDs.

### Typical implementation API
```swift
// Proposed, not compilable as-is
protocol VerificationBackend: Sendable {
    var capabilities: BackendCapabilities { get }
    func check(_ obligation: Obligation, budget: Budget) async -> Evidence
}
protocol EffectDriver: Sendable {
    func perform(_ request: EffectRequest) async -> EffectOutcome
}
```
Avoid protocol abstraction for every primitive; start with value AST enums. Separate model IDs from source locations and display labels. Generate `Sendable` value types; prohibit custom `Equatable`/hash semantics for model state. Public serialization is an interoperability contract, not Swift synthesized `Codable` stability.

## 3. Cross-domain product example
Checkout state `payment`, `modal`, `requestGeneration` is shared. `Flow` projects modal navigation, `Layout` projects rects, `Motion` projects offset and time, `Logic` models order commit, `Concurrency` maps external request result to event. A single law says processing implies no dismiss and no background activation. It must quantify over the same reachable states and input policy; separately proving local facts is not enough unless assumptions are discharged. Avoid a giant combined model: slice using property dependencies, preserve relevant nondeterminism and validate abstraction soundness.

## 4. Evolution
MVP interpreter, finite explorer, linear layout/motion subset. Lean and Z3 optional later. Code generation is not a requirement for alpha; before offering it, differential test against interpreter and decide whether generator correctness is proved, validated per translation, or trusted. Runtime fast paths must preserve documented semantics and have equivalence evidence. Record breaking IR schema changes via ADR and migration, invalidate all affected evidence.
