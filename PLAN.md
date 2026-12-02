# Implementation plan

Implemented milestones have runnable code and inspectable evidence. A partial
milestone retains the acceptance criteria for its remaining work.

Use the [handover comparison](docs/HANDOVER.md) to look up the original
V-001–018 tickets, worked examples and outstanding acceptance criteria. The
stages below group work by the fragments supported in this repository.

## Stage 0: Repository and finite modal starter (starter implemented)

Deliver package boundaries, policies, typed finite tables, a runtime, finite-state
laws, an explorer, a SwiftUI store and a manual-tick modal demo.

Acceptance:

- Root, tools and example manifests compile with the tested toolchain.
- Modal `modal.valid-state` closes 6 reachable states and 18 edges: EXHAUSTIVE.
- Mutation of the opening-half dismissal reaches invalid; the shortest trace
  `present, tick, dismiss` is replayed through the production runtime and refuted.
- Initial-state violations, stuttering, invalid IR, finite numeric input checks,
  state budgets and depth truncation have tests. Budgets cannot produce PROVED.
- Native adapter trace and native hosting smoke tests pass on macOS.
- Lean/Z3 return UNSUPPORTED, unknown CLI options fail, and no production product
  links tools. Actual execution evidence is recorded in docs/VALIDATION.md.

This stage does not prove modal geometry, continuous motion or native UI fidelity.

## Stage 1: Complete the modal contract (finite laws implemented)

The model, explorer and evidence pipeline implement the first four tasks. The
AppKit geometry harness and Workbench UI suites cover part of the native matrix.

1. Add typed scalar/Boolean expressions, field projections and edge predicates
   to the IR. Serialize canonically and reject unsupported constructs.
2. Move modal progress, geometry, interaction and route projections from Swift
   functions into that executable IR. Both runtime and backends interpret it.
3. Express independent cross-domain laws from Examples/Modal/SPEC.md, including
   valid destination, disabled interaction while transitioning, viewport containment
   and interruption continuity. Add mutations that break each law independently.
4. Add per-law JSON reports with model/law/assumption hashes and replay files;
   keep status and evidence provenance separate.
5. Build a native modal geometry/input/accessibility harness, as described in
   docs/NATIVE_CONFORMANCE.md, with measured tolerances and matrix metadata.

Acceptance: each model law either closes its declared finite domain or reports
its exact bound/limitation. Every injected bug is caught by the intended check.
The model → runtime → native observations path has reproducible artifacts;
native tests remain TESTED. No pixel or geometry promise derives from model-only
success. Verify iOS Simulator separately before claiming iOS support is tested.

## Stage 2: Numeric semantics and Z3 (implemented for the declared fragments)

Checked Int64 rectangles and exact interpolation use integral endpoints and
thousandth-point samples. The modal's binary64 projection semantics are separate.
Z3 checks finite closure certificates and independent exact-real motion and
containment obligations with emitted, hashed SMT-LIB source.

- Choose exact rational / checked fixed-width / explicit floating-point semantics
  for each expression sort; encode overflow and domain guards.
- Implement the backend protocol, supported-fragment validation, resource limits,
  solver version capture and SMT-LIB artifact emission.
- Establish finite differential fixtures between interpreter and encoding.
- Add rational linear-motion bounds and rectangle constraints for declared domains.

Acceptance: satisfiable counterexamples replay, unsatisfiable results identify the
solver trust basis, timeout/unknown/unsupported are preserved, and no sampling test
is relabeled as continuous-time proof. Use the policy's trust-qualified PROVED
status only for actually discharged obligations. Test corrupted/mismatched inputs.

## Stage 3: Lean semantics and primitive theorems (implemented for the declared fragments)

Lean 4.19.0 checks reachability preservation on the generated finite relation
and natural-weight motion and rectangle theorems. The axiom audit is empty for
accepted artifacts. The Lean source checks the finite truth table supplied by
the Swift interpreter.

- Pin Lean and library versions; define the IR semantics in Lean.
- Prove invariant preservation for the finite transition fragment and reusable
  linear motion / bounded value / exclusive selection contracts as supported.
- Emit explicit assumptions and replay proofs with the trusted kernel; audit
  theorem dependencies and axioms. Do not use admitted holes as acceptance.
- Connect interpreter conformance obligations to the exported semantics.

Acceptance: clean replay from recorded inputs, no unauthorized axioms or holes,
negative proof fixtures rejected, theorem statements bound to source hashes.
Runtime correspondence must remain an explicit assumption until independently
established; a Lean theorem alone does not prove Swift machine code.

## Stage 4: Incremental and compositional verification (local implementation)

Explorer checks have a local content-addressed cache and fresh audit. The
obligation graph tracks the linear-motion dependency of rectangle containment.
Swift validates endpoint and numeric prerequisites at composition time.
Solver evidence is regenerated. Benchmark results are in the validation record.

- Obligation graph, stable canonical IR, content-addressed artifacts, explainable
  cache keys, `check --changed`, and fresh audit mode.
- Contract instantiation with assumption discharge, interference checking and
  cross-domain obligations. Never reuse a proof solely by primitive name.

Acceptance: changes to law, model, assumption, dependency, semantics, tool version,
flags, bounds, platform or artifact invalidate affected evidence; cold/warm and
fresh/cached runs agree. Corrupt entries fail closed. Unaffected obligations reuse
only compatible evidence. Benchmark synthetic 10/100/1000-obligation projects and
publish measurements before promising performance targets.

## Stage 5: Native and runtime hardening (Workbench examples tested)

The iOS and macOS Workbench exercises a bounded checkout route model with
generation-checked replies, interruptible motion, an exact layout inspector and
shared design-system controls. AppKit geometry tests and Xcode UI tests cover
the cases named in the validation record. The broader release matrix remains
open.

Expand adaptive layouts, accessibility, safe-area and dynamic-type behavior;
introduce effect protocols, cancellation and scheduling assumptions deliberately.
Compare any specialized evaluator/code generator against the reference interpreter.

Acceptance: supported OS/device matrix runs, binary dependency inspection excludes
verification tools, benchmarks state workloads, UI divergences produce artifacts,
and release documentation clearly separates model guarantees, runtime evidence,
native tests, assumptions and unverified behavior.

## Decisions intentionally left open

Stable public DSL shape, additional exact numeric sorts, richer effect and
scheduling semantics, remote cache trust and signing, and the release support
matrix remain open. The existing semantics and evidence scopes are versioned.
