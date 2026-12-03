# 09 · Architecture decision records

> Imported from the Vung design handover v0.1 (written 2026-12-02, before the implementation). It is the
> proposed design and the reference for what "the plan" means. Diagrams and links to files outside this repository
> are omitted. For what is actually built, read [the comparison](../HANDOVER.md).

| ADR | Decision / rationale | Revisit when |
|---|---|---|
| 001 | Model-first executable IR; no duplicate implementation; agent can refactor. Code-first requires Swift semantics translator and is not critical to differentiation. | Existing-code demand justifies a supported frontend. |
| 002 | Laws independent of model; human approval on changes. Prevent tautological verification. | Never weaken; improve approval ergonomics. |
| 003 | Monorepo multi-product SPM; shared semantic version. | Dev tool resolution/link graph warrants separate package. |
| 004 | Interpreter first; codegen optional. Small trusted reference and differential tests. | Profile shows runtime hot paths need specialization. |
| 005 | Backend agnostic; explorer first, Z3 for exact constraint subset, Lean for checked reusable theorems. | Measured capability/cost supports alternative engines. |
| 006 | Controlled vs observed UI separated; no claims about Apple private layout/compositor. | Public exact semantics or independently validated adapter becomes available. |
| 007 | Bounded integer semantics, exact geometry and explicit quantization. | Floating-point verification can provide sound error bounds. |
| 008 | Explicit event/effect model, no arbitrary async code inside transitions. | Verified effect system expands with defined semantics. |
| 009 | Proof/verified cache content-addressed, strict policy. | Never trust undocumented cache shortcuts. |
| 010 | Native external systems contracts + conformance, not end-to-end exactly-once proof. | New formally verified DB/processor adapter with evidence. |
| 011 | Graphics and diagnostics are agent-readable; visual replay is derived from exact trace. | Add native replay tooling after trace format stabilizes. |

## Alternatives considered
- Vibestack-style external model + generated core: useful codegen/protection patterns; Vung chooses Swift authoring + shared IR, can later generate Swift. Lynx-style code-first translation: useful law/proof philosophy, not arbitrary Swift translation in MVP. Hybrid architecture is optional long-term; a disciplined model-first system minimizes compiler complexity if agents can adapt production code.
- Pure runtime assertions: fast adoption but checks only executed paths. Use as conformance evidence, not substitute for proof.
- All Lean or all Z3: overly constrains domain. Explicit graph search gives short concrete traces, SMT geometry, Lean reusable math, testing actual OS behavior.

## Primary references for implementers
These are starting points, not audited dependencies or version pins. Verify current APIs/licensing and pin versions at implementation time.
- [Vibestack repository](https://github.com/lalalune/vibestack) — spec-driven workflow and conformance inspiration.
- [Dashbit: Formally verifying Erlang/Elixir programs with Lean](https://dashbit.co/blog/formally-verifying-erlang-elixir-programs-with-lean) — law-first and proof-agent inspiration.
- [Lean reference](https://lean-lang.org/doc/reference/latest/) and [Lean mathlib](https://github.com/leanprover-community/mathlib4) — theorem tooling.
- [Z3 guide](https://microsoft.github.io/z3guide/) and [SMT-LIB](https://smt-lib.org/) — supported theories/solver statuses.
- [Swift Package Manager](https://www.swift.org/documentation/package-manager/) and [Swift concurrency](https://docs.swift.org/swift-book/documentation/the-swift-programming-language/concurrency/).
- [Apple SwiftUI Layout](https://developer.apple.com/documentation/swiftui/layout), [SwiftUI Animatable](https://developer.apple.com/documentation/swiftui/animatable), [Apple XCTest](https://developer.apple.com/documentation/xctest).
- [PostgreSQL transaction isolation](https://www.postgresql.org/docs/current/transaction-iso.html), [Vapor docs](https://docs.vapor.codes/).
