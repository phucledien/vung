# vung.

**Don't just build it. Prove it.**

Vung (from Vietnamese **vững**, meaning solid or steadfast) is an experimental,
agent-native Swift formal verification framework for interactive applications.
The goal is reusable, verifiable primitives for logic, layout, flow, and motion.
The tagline is a direction, **not a claim that this starter is formally proved**.

## What works today

- A small executable, typed finite-state IR with validated transition tables.
- A runtime and breadth-first explorer using the same transition semantics.
- An independently written modal state invariant, with a replayable negative fixture.
- Small rectangle, exclusive-route, and sampled linear-motion primitives.
- A SwiftUI observable adapter and a runnable macOS modal demo with manual ticks.
- Separate development tools with explicit evidence statuses and JSON output.

**No Lean proofs, Z3 integration, continuous animation verification, incremental
cache, general-purpose Swift DSL, code generator, or fully verified runtime exist
yet.** Layout/motion projections are Swift functions tested at finite samples;
they are not yet represented in an exported symbolic IR. See [PLAN.md](PLAN.md).

## Run the vertical slice

Requires a Swift 6 toolchain; native UI targets require an Apple SDK. The package
declares macOS 14 / iOS 17 minimums. See [validation](docs/VALIDATION.md) for the
actual tested environment rather than assuming every declared platform passed.

```sh
swift test
swift test --package-path Tools
swift run --package-path Tools vung check modal
swift run --package-path Examples/Modal/App VungModalDemo
```

The explorer should report `EXHAUSTIVE` for `modal.valid-state`, with **6 reachable
states and 18 checked state/action edges**. That means the finite model never
reaches `.invalid`, under the listed assumptions. It does not certify the whole
application, native rendering, liveness, or continuous time.

```sh
swift run --package-path Tools vung check modal --backend lean
swift run --package-path Tools vung check modal --backend z3
```

These report `UNSUPPORTED` and exit 2, deliberately. `init`, `prove`, `audit`,
`replay`, `check --changed`, and `check --all` are roadmap commands, not available
commands. Counterexample replay currently exists as a test, not a CLI command.

## Adopt only what you need

The root Swift package exports independently selectable `VungLogic`, `VungLayout`,
`VungFlow`, and `VungMotion` products, plus `VungCore`, `VungRuntime`, `VungSwiftUI`,
and an explicitly example-only `VungModalExample`. There is no required umbrella
product. Layout and Motion have no other Vung dependencies. Logic and Flow depend
only on Core. SwiftUI depends on Core and Runtime, not on the modal example.

```swift
// In an application's Package.swift target dependencies after adding Vung:
.product(name: "VungLogic", package: "vung"),
.product(name: "VungRuntime", package: "vung")
```

Production targets have no dependency on `Tools/`. The explorer, Lean/Z3 adapter
stubs, and CLI live in that separate Swift package; solvers will remain development
dependencies. APIs are experimental, unversioned, and not source-stable.

## Design map

| Document | Purpose |
| --- | --- |
| [PLAN.md](PLAN.md) | Stages, acceptance gates, and first implementation tasks |
| [ARCHITECTURE.md](ARCHITECTURE.md) | Packages, shared IR, runtime, backend boundaries |
| [Semantics](docs/SEMANTICS.md) | Exact current execution semantics and numeric limits |
| [IR evolution](docs/IR.md) | Typed IR fragment and path to symbolic expressions |
| [Trust boundaries](docs/TRUST_BOUNDARIES.md) | What each result relies on and excludes |
| [Specification policy](docs/SPEC_POLICY.md) | Law ownership, spec changes, anti-vacuity rules |
| [Proof policy](docs/PROOF_POLICY.md) | Evidence statuses, acceptance, proof audit rules |
| [Agent workflow](docs/AGENT_WORKFLOW.md) | Law → model → evidence → review loop |
| [Caching and composition](docs/CACHING_AND_COMPOSITION.md) | Dependency keys and assume/guarantee design |
| [Native conformance](docs/NATIVE_CONFORMANCE.md) | SwiftUI test scope and remaining harness work |
| [Modal specification](Examples/Modal/SPEC.md) | First end-to-end slice and limitations |
| [Validation](docs/VALIDATION.md) | Actual checks and remaining blockers |

## Repository layout

```text
Sources/                  Production-sized building blocks and SwiftUI adapter
Tests/                    Runtime, primitive, adapter, native hosting smoke tests
Tools/Sources/            Explorer, result vocabulary, CLI, Lean/Z3 stubs
Tools/Tests/              Exhaustion, limits, mutation and replay checks
Examples/Modal/Model/     Shared modal model and independent state invariant
Examples/Modal/App/       Separate runnable macOS SwiftUI example
docs/                     Contracts, trust, policies, and implementation guidance
.github/workflows/        Package tests, CLI checks and example compilation
```

Contributions start with [AGENTS.md](AGENTS.md). No license has been selected yet;
public visibility alone is not an open-source license grant.
