# Execution semantics: finite-table-v0

## Closed finite systems

A model is `(S, A, s0, T)`: ordered unique nonempty state and action domains,
one initial state in S, and a partial deterministic transition table
`T : S × A ⇀ S`. Construction rejects out-of-domain entries and duplicate
state/action pairs, even if the duplicate has the same target.

The executable total transition is:

```text
step(s, a) = T(s, a)     when a table entry exists
             s           otherwise (stutter)
```

Calling step outside S or A throws. Runtime state is private to `Machine` and
starts at s0. A send is one sequential atomic step. The SwiftUI store sends on
the main actor; no scheduler, wall clock, I/O, fairness, thread interleaving,
unbounded data, nondeterminism or effect handler is modeled.

Generic State/Action values must have stable, pure equality and hashing while
used by the model. Immutable enums satisfy this intended usage. The generic
Swift constraints cannot prove that arbitrary user-defined Hashable code obeys
it; that behavior remains an assumption of this prototype.

## Laws

`StatePredicate` is membership, negation, conjunction or disjunction. Empty
conjunction is true; empty disjunction is false. An invariant is a requirement
identifier, human-readable requirement, and such a predicate. The meaning is
`∀ s ∈ Reach(s0, step). predicate(s)`. Stable unique law identifiers are a caller
policy today, not enforced by the type system.

Laws cannot currently quantify over transitions, traces, numeric expressions,
time or effects. Liveness (`eventually`) is unsupported. Do not encode an eventual
property as an invariant and claim the same guarantee.

## Explorer

Breadth-first search starts at s0, checks each visited state's invariant, and
enumerates every declared action. Previously discovered states are deduplicated;
this is sound only for state predicates over a Markov model, not arbitrary
history-dependent properties. Domain order determines deterministic tie-breaking
for shortest counterexample traces. Initial-state violations have an empty trace.

`EXHAUSTIVE` requires a closed reachable graph: every explored successor is
already visited or is enqueued and subsequently checked. `BOUNDED` means all
reachable states through maxDepth were checked and deeper states remain.
`UNKNOWN` means the state budget prevented completion; partial observations must
not be treated as bounded completion. Negative budgets produce `ERROR`.
This implementation has no timeout or cancellation mechanism yet.

An observed violation produces `REFUTED` with the shortest discovered trace;
tests replay it via `Machine`. Missing transitions stutter and count as checked
edges. Unreachable declared states need not satisfy an invariant.

## Numbers, geometry, and motion

Rectangles use finite Swift Double logical-point coordinates. Width and height
must be nonnegative; coordinates and their maximum extents must remain finite.
Containment is inclusive at edges and uses floating-point comparisons. These
are not mathematical real numbers and carry no symbolic proof.

UnitProgress rejects NaN, infinity and values outside [0,1]. LinearMotion samples
`(1-p)*from + p*to`, rejecting nonfinite inputs or output. It does not clamp
rounding errors and does not guarantee real-valued bounds for every floating-point
input. Exact rational semantics, overflow policy, signed zero, rounding and
real-to-float refinement must be specified before numeric backend claims.

The modal only samples progress 0, 0.5 and 1. Tick means one discrete advancement,
not elapsed seconds. Reversal preserves the current sample, but there is no
velocity, acceleration, duration, frame pacing, spring or continuous trajectory
in the current model. The demo intentionally adds no implicit SwiftUI animation.
