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
| Projection → geometry/motion | Ordinary Swift Double functions | Sample tests only, no continuous or symbolic guarantee |
| Runtime → observable adapter | Main actor, observable store and action wiring | Trace replay test; independent runtime oracle still needed for broad conformance |
| Adapter → native SwiftUI | SwiftUI/AppKit/UIKit, layout, input and accessibility engines | Root hosting smoke only; real modal observation suite planned |
| IR → Z3 (future) | Encoding, solver, theory selection or checked certificates | Stub only; no SMT guarantee today |
| IR → Lean (future) | Encoding, theorem statement, allowed axioms, Lean kernel | Stub only; no proof replay today |
| Evidence → cache (future) | Canonical identity, integrity, dependency completeness | Not implemented; reports are not reusable attestations |

The reference interpreter is shared by runtime and explorer, so a shared bug can
evade comparison. Independent golden traces, mutation fixtures and eventual Lean
semantics/differential encodings mitigate this; equality between two callers of
the same function is not a proof of interpreter correctness.

## Scope a claim

Every future accepted claim must name model and law identity, semantics version,
assumptions, backend/tool versions, domains/bounds, evidence artifacts and native
coverage if relevant. The starter CLI emits a smaller non-cacheable report with
law, model label, semantics, bounds, assumptions and observed counts. It has no
source hash binding and must not be reused after code changes.

Model safety excludes OS bugs, GPU behavior, native input dispatch, accessibility,
screen sizes outside the stated viewport, external code/effects, memory safety of
the entire application, arbitrary Swift, network services and physical time.

## Native refinement

Future conformance compares projected observations with platform measurements:
state and route identity exactly; geometry within a declared measured tolerance;
input/accessibility against explicit event expectations. A mismatch refutes
adapter conformance for that test case, not necessarily the model theorem.
Passing a finite native matrix is TESTED, never universal native correctness.
