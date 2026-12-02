# Execution semantics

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

The `finite-projections-v1` fragment adds scalar and Boolean fields and laws
that quantify over reachable states, each outgoing action edge, or a fixed
continuation from each reachable state. A state law reads the source. Edge and
path laws can read both endpoints. A path law with two `tick` actions imposes a
conditional response after those ticks. Unbounded time and effects are outside
this semantics.

## Explorer

Breadth-first search starts at s0, checks each visited state's invariant, and
enumerates every declared action. Previously discovered states are deduplicated. Each edge and fixed path is
checked from its source, so the check depends only on that state and the action
sequence. Domain order determines deterministic tie-breaking
for shortest counterexample traces. Initial-state violations have an empty trace.

`EXHAUSTIVE` requires a closed reachable graph: every explored successor is
already visited or is enqueued and subsequently checked. `BOUNDED` means cases whose witness fits within maxDepth were checked and
deeper states, edges, or fixed continuations remain.
`UNKNOWN` means the state budget prevented completion; partial observations must
not be treated as bounded completion. Negative budgets produce `ERROR`.
The finite explorer uses state and depth budgets. Lean and Z3 subprocesses
have separate wall-clock timeouts.

An observed violation produces `REFUTED` with the shortest discovered trace.
The replay command verifies its identities and evaluates the violated law after
executing the trace via `Machine`. Missing transitions stutter and count as checked
edges. Unreachable declared states need not satisfy an invariant.

`checkRecovery` first closes the reachable graph under a state budget. It then
follows edges backwards from the destinations. Every reachable source must
be marked by that search. If a source is trapped, the result includes a path
from the initial state to it. If no source is reachable, the checker reports
`UNKNOWN`. This check allows infinite retries alongside paths to recovery.

## Numbers, geometry, and motion

Rectangles use finite Swift Double logical-point coordinates. Width and height
must be nonnegative; coordinates and their maximum extents must remain finite.
Containment is inclusive at edges and uses floating-point comparisons. These
are not mathematical real numbers and carry no symbolic proof.

UnitProgress rejects NaN, infinity and values outside [0,1]. LinearMotion samples
`(1-p)*from + p*to`, rejecting nonfinite inputs or output. It does not clamp
rounding errors and does not guarantee real-valued bounds for every floating-point
input. Exact rational semantics, overflow policy, signed zero, rounding and
real-to-float refinement must be specified before extending the symbolic proof
to this floating-point implementation. A separate exact primitive accepts
integral endpoints and progress in thousandths. Its result retains an Int64
numerator. [Exact interpolation](../Sources/VungMotion/README.md)

The modal only samples progress 0, 0.5 and 1. Tick means one discrete advancement,
not elapsed seconds. Reversal preserves the current sample, but there is no
velocity, acceleration, duration, frame pacing, spring or continuous trajectory
in the current model. The demo intentionally adds no implicit SwiftUI animation.
