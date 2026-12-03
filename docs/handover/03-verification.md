# 03 · Laws, proofs, obligations and trust

> Imported from the Vung design handover v0.1 (written 2026-12-02, before the implementation). It is the
> proposed design and the reference for what "the plan" means. Diagrams and links to files outside this repository
> are omitted. For what is actually built, read [the comparison](../HANDOVER.md).

## Independent obligations
A law has stable ID, owner, requirement reference, predicate, scope, assumptions, required evidence grade and model bindings. Store laws and assumptions in protected files with semantic hash and approval manifest. Authoring example (pseudocode):
```swift
Laws(for: checkout) {
    Invariant("checkout.oneActive") { s in s.activeRequests <= 1 }
    Always("checkout.blockDismiss", when: processing) { !canDismiss }
    PrePost("checkout.successOnce", event: success) { old, next, e in
        next.commits <= 1 && (e.token != old.token ==> next.commits == old.commits)
    }
    CanReach("checkout.recover", from: nonterminal, to: recovery)
}
```
`Requires` restricts domain; law is not an executable guard. Validate satisfiability (SMT or witness + explicit scope), flag unreachable antecedents, check initial-state existence, transition enabledness, and law activation coverage. No vacuity accepted for critical laws without approved justification. `P ⇒ Q` when P is impossible is logically true but not useful. Mutation tests test requirement sensitivity, not proofs.

### Engine routing
| Obligation | First backend | Meaning of success |
|---|---|---|
| Finite invariant/reachability | BFS explorer | complete reachable finite graph; initial states and trap paths covered |
| Arithmetic and rectangle constraints | SMT QF_LIA/LRA | unsat of assumptions ∧ negation, within exact theory |
| Linear/monotone curves | Verified primitive theorem + endpoint constraints | proof over declared continuous domain |
| Polynomial trajectory | supported SMT/interval proof | conservative proof, no unproved gaps |
| Recursive or inductive primitive | Lean | kernel accepted theorem over declared semantics |
| Native SwiftUI or real DB | conformance harness | sampled execution evidence only |

SMT: satisfiable -> concrete/abstract witness; attempt to replay/validate; abstract witness marked explicitly; unsatisfiable -> model proof subject to trusted solver/lowering unless checked certificate; unknown -> UNKNOWN; timeout -> TIMEOUT. Never interpret a missing counterexample as unsat. Split complex obligations into smaller lemmas where sound. Keep source maps from theorem and formula IDs back to law/model nodes. Lean: generate theorem statement deterministically from IR and law, store user proof separately, elaborate with pinned toolchain and audit transitive axioms; reject `sorryAx` and nonallowlisted assumptions. A Lean proof of the wrong theorem is not evidence. Theorem statement hash and trusted semantics digest must match manifest. Treat Lean elaborator plugins/tactics as executable code; sandbox, no network, read-only toolchain, resource limits, separate proof process. Proof term/kernel check is different from generation time. Do not claim Z3 proofs are Lean-checked unless actually certified.

### Result vocabulary
| Status | Required condition | Can satisfy strict proof? |
|---|---|---|
| PROVEN | checked theorem or complete decision procedure over declared scope | yes, if matching required scope and trust policy |
| BOUNDED | completed exact bounded search (state/depth/time domain specified) | only if requirement explicitly bounded and policy accepts |
| TESTED | concrete test/property sampling/native conformance | no |
| FAILED | violation, model trap, or validated counterexample | no |
| UNKNOWN | unresolved, invalid evidence, unsupported by current search strategy | no |
| TIMEOUT | budget exhausted before claim complete | no |
| UNSUPPORTED | construct/scope not supported by backend | no |

No aggregate `PASS` can hide missing/unknown required laws. A report may include local proof and native observed tests for same requirement, shown separately. `PROVEN` is not equivalent to entire application correct; always emit target, assumptions, bounds, model/law/semantics digest, engine and evidence type. If required scope is unbounded and proof only finite, policy must fail.

## Trust boundary
TCB includes formal semantics, evaluator/generator, backend lowering, solver/kernel and toolchain, proof checker, build manifest binding, environment abstractions, runtime adapters and cache verification. Different guarantees depend on different parts of TCB. External services (OS, database, processor) are not verified by the model. Explicit assume-guarantee contract: payment idempotency by stable order key is external; local one-in-flight cannot prove one external charge. Database atomicity requires actual transaction/constraints and integration evidence. User accessibility requires native tests, not only geometric rectangle proof.


## Composition
For module M, contract `A_M ⇒ G_M` over interface projection. Validate type and semantic compatibility, environment assumptions, initial states, feedback/circular dependencies, noninterference/frame conditions, shared clock semantics. Do not assume guarantees from another module without proving its assumptions. Cycles require joint reasoning or sound assume-guarantee rule; no circular self-justification. E.g. Layout guarantees hit rect in container given viewport width ≥320; Flow must ensure action visibility and not silently assume viewport bound; adapter confirms range or falls back. Reuse public theorem hashes only if obligations depend solely on unchanged abstract contract, not hidden implementation. Add a composition counterexample where each module valid locally but combined contract fails.

## Proof engineering and standard library
Prove primitives once: bounded counter, linear interpolation, finite stack, generation guard, exclusive selection; use lemma instantiation plus explicit preconditions. Require constructor invariant, preservation for every public operation, definedness, and model/runtime conformance. Example `linearBetween`: for rational a,b and u∈[0,1], min(a,b)≤a+(b−a)u≤max(a,b). Application checks endpoint + size + error margin. Proof does not claim visual smoothness. Reuse theorem artifacts by content hash; audit axiom dependency; use `lake build` and clean rebuild in release gate. Agent proposes proofs; tool checks; no manual result override.
