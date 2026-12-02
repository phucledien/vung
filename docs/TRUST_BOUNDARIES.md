# Trust boundaries

Sharing IR reduces drift; it does not remove trust. A successful checker can
faithfully establish the wrong requirement, and a correct model can be rendered
incorrectly by the platform.

| Boundary | Trusted or assumed today | Evidence / remaining gap |
| --- | --- | --- |
| Product intent → laws | Human requirements and law author | Review plus deliberate counterexamples; no automated intent proof |
| Swift model → finite IR | Constructor validation, stable value equality/hash | Negative construction tests; no frontend theorem |
| IR → execution | `FiniteModel.step`, Machine, Swift compiler/stdlib and hardware | Runtime trace fixtures; interpreter remains trusted |
| IR → explorer result | BFS, predicate evaluator, domains, resource accounting | Exhaustion/limit/mutation tests; checker is not formally proved |
| Projection → geometry/motion | Typed binary64 interpreter and checked integer primitives | Finite model checks, separate exact arithmetic proofs and sample tests |
| Runtime → observable adapter | Main actor, observable store and action wiring | Trace replay test; independent runtime oracle still needed for broad conformance |
| Adapter → native SwiftUI | SwiftUI/AppKit/UIKit, layout, input and accessibility engines | Measured modal geometry and native Workbench UI interactions |
| IR → Z3 | Certificate generation, SMT-LIB encoding and solver | Saved finite queries and separate exact-real primitive proofs |
| IR → Lean | Certificate generation, theorem statement and pinned kernel | Reachable-step preservation and exact primitive proofs; empty transitive axiom audit |
| Evidence → cache | Canonical identity, local files, dependency completeness | Checked per-law report digests and fresh audit |

The reference interpreter is shared by runtime and explorer, so a shared bug can
evade comparison. Independent golden traces, mutation fixtures and eventual Lean
semantics/differential encodings mitigate this; equality between two callers of
the same function is not a proof of interpreter correctness.

## Scope a claim

Every future accepted claim must name model and law identity, semantics version,
assumptions, backend/tool versions, domains/bounds, evidence artifacts and native
coverage if relevant. The CLI records those identities alongside its result. Finite solver and kernel
checks rely on the Swift interpreter for the law truth table and on the
generator for transition correspondence. The exact primitive obligations are
checked independently of those truth tables.

Model safety excludes OS bugs, GPU behavior, native input dispatch, accessibility,
screen sizes outside the stated viewport, external code/effects, memory safety of
the entire application, arbitrary Swift, network services and physical time.

## Native refinement

Native conformance compares projected observations with platform measurements:
state and route identity exactly; geometry within a declared measured tolerance;
input/accessibility against explicit event expectations. A mismatch refutes
adapter conformance for that test case, not necessarily the model theorem.
Passing a finite native matrix is TESTED, never universal native correctness.
