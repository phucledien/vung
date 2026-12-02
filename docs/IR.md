# Typed IR and evolution

## Current fragment

`FiniteModel<State, Action>` plus `Transition<State, Action>` prevents mixing
action/state domains at compile time and validates membership and determinism
at construction. Arrays preserve a traversal order. The runtime and explorer
consume the same immutable value and the same `step` implementation. Laws have
a separate `StatePredicate<State>` expression tree.

This is executable typed IR, but it is **not** yet a typed numeric expression
language, a serializable interchange format, or a formally defined Lean IR.
The modal's layout, progress and route projections are ordinary Swift functions.
Their tests provide TESTED evidence, not translated symbolic guarantees.

## Proposed next fragment

- Explicit value sorts: Bool, finite enums, bounded integers and a selected exact
  rational representation. Float support requires separate semantics.
- Typed expressions: literals, field reads, Boolean operators, comparison and
  supported arithmetic; no opaque Swift closures accepted for proof export.
- Transition nodes: guard, simultaneous assignment from pre-state, explicit
  effect requests, and deterministically ordered rule selection or rejection of
  ambiguous guards. Select and document one policy before implementation.
- Typed projections for geometry, route and motion; separate observation laws.
- Law ASTs for state, edge and later temporal properties with capability checks.

The elaborator must reject unsupported syntax rather than silently approximate
it. Export should retain source locations for diagnostics. Backend lowering must
preserve sorts and numeric semantics; the Swift frontend cannot smuggle arbitrary
code into a verified expression by hiding it behind a callback.

## Identity and normalization

Future canonical serialization needs a schema version, explicit tags, stable
symbol identifiers, numeric encodings and deterministic ordering. Semantic hashes
must exclude incidental source locations but include every execution-relevant
field. Hash collisions and malformed decoding must fail closed. Never use Swift's
randomized `Hasher` output as a persistent evidence key.

Changing stutter behavior, arithmetic, rule priority or effects increments the
semantics version and invalidates dependent evidence. Maintain round-trip,
golden encoding, interpreter/backend differential and mutation fixtures before
enabling cache reuse or cross-process proof artifacts.
