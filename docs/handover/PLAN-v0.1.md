# Implementation plan

Status: all tickets below are proposed/unimplemented; the reference fixtures are available for comparison. Implement by vertical slice. Do not create placeholder packages claiming completed semantics. Every ticket must include an unsafe mutation that fails or an explicit explanation why it is not applicable.

| ID | Scope / dependency | Deliverable / acceptance criteria |
|---|---|---|
| V-001 | Bootstrap | SwiftPM workspace, CI for Linux/macOS, pinned Swift versions, runtime vs dev target graph; `swift test` succeeds on supported platforms; no solver imported by runtime. |
| V-002 | V-001 | Versioned typed AST, canonical JSON, stable IDs, type verifier, explicit numeric types; rejects wrong types, duplicate IDs, unknown opcodes and unsafe overflow. Golden serialization + schema tests. |
| V-003 | V-002 | Pure evaluator and transition semantics; guard false is blocked; simultaneous assignment uses pre-state; effect outputs only after commit; test traps, competing rules, event domain violations. |
| V-004 | V-002 | Independent laws DSL + manifest; invariant, pre/post, existential reachability; stable law IDs and assumptions. Reject empty assumption domain or report vacuity. |
| V-005 | V-003/004 | Explicit BFS explorer; deterministic minimal event trace, state hashing, budget cutoff, exhaustive completeness flag. Check initial state, accepted transitions, deadlock vs terminal. Test cycles and cutoff. |
| V-006 | V-005 | CLI, report schema, exit policy, reproducible replay. Golden report safe/unsafe checkout, unsupported and timeout cases. Replay uses model digest and verifies final violation. |
| V-007 | V-006 | iOS modal model vertical slice; stale completion, cancellation, invalid generation, duplicate operation, focus/hit policies. Controlled transition with linear bounds; simulated adapter and native observation tests distinctly reported. |
| V-008 | V-002/003 | Layout scalar/rectangle geometry, piecewise linear layout, environment bounds, hit-target contracts. SMT-LIB lowering for QF_LRA and integer subset. Unsat/unknown/sat distinguished; rational witness concretized or marked abstract. |
| V-009 | V-008 | Motion linear/piecewise polynomial, deterministic virtual clock, endpoint/duration/interruption semantics; verify continuous path not frame samples; regression overshoot, reduce motion, clock jump; runtime bounds test. |
| V-010 | V-004/005 | Flow contracts: existential recovery, safety, temporal fairness and cycle semantics. SCC analysis or supported backend; avoid declaring liveness solely from reachability. |
| V-011 | V-005/007 | Explicit effects, generation tokens, pending registry, bounded scheduler; explore late/duplicate callback, cancellation, retry; adapter integration and controlled Swift concurrency. |
| V-012 | V-002/008 | Lean backend, generated theorem obligations, pinned toolchain, allowlisted transitive axioms, proof manifest; deliberately reject `sorry`; initial primitive proof library. |
| V-013 | V-006/012 | Content-addressed cache, dependency invalidation, assume-guarantee validation, cache explanations, cold/warm checks. Test semantic version changes, option changes, stale/corrupt cache and parallel writes. |
| V-014 | V-007/009/010 | Native iOS demo with SwiftUI controlled layout/motion, accessibility hit-test checks, injected virtual clock, replay artifact; run on supported simulator(s). |
| V-015 | V-009/010/011 | macOS workspace demo: resize, focus restoration, keyboard commands, interrupted panel; measured geometry/focus tests. |
| V-016 | V-011/013 | Swift server demo: transactional inventory/reservation idempotency, Postgres integration, concurrency tests and explicit DB assumptions. |
| V-017 | V-013–016 | Benchmark harness, release-mode raw samples; cold vs warm; peak RSS and frame instrumentation; scaling plots; CI budgets based on measured baseline. |
| V-018 | V-017 | Hardening: proof security, reproducibility, source mappings, documentation, release checklist; validate all module installation combinations. |

## Milestones
**M0** V-001–006: first real verification and replay. **M1** V-007–011: differentiating UI/motion slice; executable DSL remains small. **M2** V-012–013: reusable proofs, incremental checks. **M3** V-014–018: platform demonstrations, integration evidence, measured performance. Parallelize independent tasks only after IR/semantic contracts stabilize. Do not interpret milestones as promised delivery dates.

## Release gates
- Alpha: typed interpreter, explorer, report and trace contracts, negative model fixtures, checked numeric semantics. No `PROVEN` from partial exploration.
- Preview: geometry and motion supported subset, native observation tests, explicit external contracts, verified primitive registry.
- Production candidate: independent review of TCB and semantics, reproducible toolchain, adversarial tests, published limits, cache soundness validation, platform matrix, compatibility policy, measured performance and security review.

Non-goals: arbitrary Swift verification, full SwiftUI compositor verification, visual aesthetics, automatic proof for arbitrary programs, unbounded effects without abstraction, real-time device guarantees, GPU/Metal proofs, general-purpose compiler, remote execution in alpha.
