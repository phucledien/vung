# Execution semantics

Two semantics versions exist while the code migrates.

| Version | Status | Used by |
| --- | --- | --- |
| `guarded-v1` | Target. New models and laws use it. | The guarded checkout, `ModelRuntime`, `ModelExplorer`, `vung check checkout-guarded` |
| `finite-table-v0`, `finite-projections-v1` | Legacy, pending removal. | The modal, the legacy checkout, `Machine`, the Workbench app, the cache, interchange reports, Lean and Z3 certificates |

The guarded checkout is checked but no app executes it yet. The [plan](../PLAN.md) lists the order of removal.

## guarded-v1

### Model

A model has an ID, ordered state fields, events, effects and transitions. [Serialized form](IR.md) · [Source](../Sources/VungIR/Model.swift)

- A **state field** has an ID, a sort and one initial value. A state is one value per field. There is exactly one initial state.
- An **event** has an ID and typed parameters. An **effect** has an ID and typed parameters.
- A **transition** (rule) has an ID, the event it handles, a Boolean guard, updates (field := expression) and emitted effects with argument expressions.

Sorts are `bool`, `int(min, max)` with inclusive 64-bit bounds, and `enum` with a nonempty list of unique tags. Every sort is finite.

`Model.init` validates a spec and rejects: an unsupported semantics string, no fields or no events, duplicate IDs, an empty sort, an initial value outside its sort, an unknown field, parameter, event or effect, an ill-typed expression, two updates of one field in one rule, `next` in a rule, and effect arguments that do not match the declaration.

### Expressions

Guards, updates, effect arguments and law predicates are one expression tree. No closure or host-language control flow takes part. [Source](../Sources/VungIR/Expr.swift)

| Form | Typing | Evaluation |
| --- | --- | --- |
| literal | bool, int or tag | The constant. A tag literal fits any enum that declares it. |
| `state(id)` | The field's sort | The field before the event. |
| `next(id)` | The field's sort | The field after the event. Only pre/post laws may use it. |
| `param(id)` | The parameter's sort | The payload of the event being handled. |
| `not`, `and`, `or`, `implies` | bool operands, bool result | `and`, `or` and `implies` short-circuit left to right. Empty `and` is true, empty `or` is false. |
| `eq` | Two bools, two ints, or two values of one enum | Equality. |
| `lt`, `le` | int operands, bool result | Comparison. |
| `add`, `sub`, `mul` | int operands, int result | Checked 64-bit arithmetic. Overflow is an evaluation error. |
| `if` | bool condition, two branches of one type | Only the chosen branch is evaluated. |

An evaluation error is an error, never a false predicate. The type checker treats every int alike; the declared bounds are checked when a value is written to a field or passed to an effect, not on intermediate results.

### Dispatch

`Model.dispatch(event, in: state)` is the single step function. It is pure. The runtime and the explorer both call it.

1. An unknown event ID, a missing or extra argument, or an argument outside its parameter's sort returns `invalidEvent`. So does a state outside the declared domain. Nothing reaches a rule.
2. Evaluate the guard of every rule for this event against the pre-state, in declaration order.
3. No guard true: `blocked`. More than one true: `trap`.
4. For the single enabled rule, evaluate every update and every effect argument against the pre-state. Updates are simultaneous: `x := y, y := x` swaps.
5. If every value fits its sort, return `accepted` with the rule ID, the next state and the effect requests.

| Outcome | State | Effects |
| --- | --- | --- |
| `accepted` | The next state is returned. `ModelRuntime` commits it. | Returned with the step, in rule order. |
| `blocked` | Unchanged | None |
| `invalidEvent` | Unchanged | None |
| `trap` | Unchanged | None |

A trap means the model is undefined at this state and event. There are three kinds.

- **Ambiguous.** Two or more rules of the event are enabled. There are no priorities.
- **Evaluation.** A guard, update or effect argument failed to evaluate. In a validated model the expected cause is 64-bit overflow.
- **Out of range.** An update or effect argument computed a value outside the sort of its target.

`ModelRuntime` owns the state. Its `dispatch` is synchronous: it commits an accepted step, then returns the outcome with the effect requests. Running an effect is the caller's job. No effect driver, scheduler or clock is modeled. The runtime records no trace. [Runtime](../Sources/VungRuntime/README.md)

### Laws

A law has an ID, a requirement sentence, a scope, a predicate and a list of assumption labels. [Source](../Sources/VungLaws/Law.swift)

| Scope | Meaning |
| --- | --- |
| `invariant` | The predicate holds in every reachable state. |
| `prePost` | The predicate holds for every accepted transition, of one named event or of all events. `state` reads the state before, `next` the state after. `param` is available only when the event is named. |
| `canReach` | Every reachable state that satisfies the source predicate has some path of accepted transitions to a state that satisfies the target predicate. This is existential. It does not say progress will happen. |

Assumption labels are strings. They are part of the evidence identity but nothing evaluates them.

### Explorer

`ModelExplorer.check` runs a breadth-first search from the initial state. [Source](../Tools/Sources/VungExplorer/ModelExplorer.swift)

- **Events.** In each state it dispatches every admissible event: every declared event with every payload in its declared domain, in declaration order. The explorer refuses a model whose payload space for one event exceeds 4,096 combinations.
- **Edges.** Only an accepted step is an edge. A blocked event is counted and is not an edge. The report gives both counts.
- **Traps.** A trap in a reachable state refutes whichever law is being checked, with the reason prefixed `Definedness`. The trace ends with the trapping event.
- **Invariant.** Checked in every visited state, including the initial state, where the trace is empty.
- **Pre/post.** Checked on every accepted transition of the law's event.
- **Can reach.** After the graph closes, a backward search from the target states marks every state that can reach one. A source state left unmarked refutes the law, with a trace from the initial state to it.
- **Traces.** Breadth-first order with declared event order makes the first violation found a shortest one in event count.

Statuses:

| Status | When |
| --- | --- |
| `EXHAUSTIVE` | The reachable graph closed, the law held everywhere, and it was exercised at least once. |
| `REFUTED` | A violation or a reachable trap was found. |
| `BOUNDED` | A state at the depth limit still had a non-blocked event. Deeper states are unchecked. |
| `UNKNOWN` | The state budget ran out, or the law was vacuous. |
| `ERROR` | A negative depth, a non-positive state budget, or a law that failed to evaluate. |

**Vacuity.** The explorer counts activations: states checked for an invariant, accepted transitions checked for a pre/post law, reachable source states for a can-reach law. Zero activations returns `UNKNOWN` with the reason "Vacuous". A law that holds only because nothing exercises it is not reported as a success.

Budgets: `ModelExplorer.check` defaults to depth 64 and 100,000 states. The CLI defaults to depth 32 and 10,000 states. A can-reach law is evaluated only when the graph closes.

The explorer does not inspect emitted effects, and no law can read them. `EXHAUSTIVE` covers the declared field and parameter bounds only. It is produced by the Swift explorer, which shares `Model.dispatch` with the runtime, so a bug in `dispatch` would affect both.

**Replay.** A `ModelWitness` holds the model spec, the law, their digests, the events and the violating state. Replay recomputes the digests, validates the model, and runs the events through `ModelRuntime`. Every event except the last must be accepted. The last may trap, for a definedness violation. Replay then re-evaluates the law. For a can-reach law it re-explores from the final state. The CLI also requires the witness's law to be one that the build declares.

### What guarded-v1 lacks

Compared with the [proposed semantics](handover/02-semantics.md):

- **Sorts.** No records, optionals, bit vectors or bounded collections.
- **Numbers.** No rationals or fixed-point values, no `div` or `mod`, no declared rounding. Geometry and motion cannot be expressed, so the modal is not ported.
- **Derived values.** No `let` bindings or derived fields.
- **Time.** No clock, ticks, durations or deadlines.
- **Initial states.** One initial state, not a set.
- **Deadlock versus terminal.** A state where every event is blocked is not classified.
- **Fairness and liveness.** No `always`, `eventually` or `deadline` scopes, no fairness assumptions, no SCC analysis. `canReach` is the only reachability scope.
- **Priorities.** Overlapping enabled rules always trap. A declared priority order is not supported.
- **Static definedness.** Overflow and out-of-range updates are found by exploration, not ruled out by the validator.
- **Effects.** No correlation IDs, outbox, effect outcomes tied to requests, or scheduler. The runtime does not record blocked events.
- **Assumptions.** Labels only. No satisfiability check.
- **Backends.** No SMT or Lean lowering. The explorer is the only engine.

## Legacy: finite-table-v0 and finite-projections-v1

The rest of this document describes the legacy semantics. It is pending removal and nothing new should be built on it. The legacy checkout table is enumerated from a hand-written Swift function, and its laws are Swift closures turned into state sets, so that example is not expressed in IR.

### Closed finite systems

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

### Legacy laws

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

### Legacy explorer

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
edges, which is why the legacy checkout reports 1,560 edges where the guarded
model reports 294 accepted transitions over the same 120 states. Unreachable declared states need not satisfy an invariant.

`checkRecovery` first closes the reachable graph under a state budget. It then
follows edges backwards from the destinations. Every reachable source must
be marked by that search. If a source is trapped, the result includes a path
from the initial state to it. If no source is reachable, the checker reports
`UNKNOWN`. This check allows infinite retries alongside paths to recovery.

### Legacy numbers, geometry, and motion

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
