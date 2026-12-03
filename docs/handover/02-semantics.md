# 02 · Normative executable semantics (v0.1 proposal)

> Imported from the Vung design handover v0.1 (written 2026-12-02, before the implementation). It is the
> proposed design and the reference for what "the plan" means. Diagrams and links to files outside this repository
> are omitted. For what is actually built, read [the comparison](../HANDOVER.md).

## 1. Typed core
Supported sorts initially: Bool, enum with finite tags, bounded signed integer `IntRange(lo, hi)`, fixed-width signed/unsigned bitvector where explicit, record of named fields, finite optional, bounded list (later). Exact rational/real geometry is verification-only or paired with an explicit runtime numeric contract. Events are typed tagged records with a domain; external payload validation precedes dispatch. Do not map Swift `Int` to Lean Int without bounds and trap semantics. Do not map CGFloat/Double to mathematical Reals and claim exact execution; see below.

```ebnf
Model      = id version StateDecl+ EventDecl+ Init Transition* EffectDecl*;
StateDecl  = id sort;
Init       = total mapping from state IDs to typed constant expressions;
Transition = id event guard update* effect*;
Update     = stateID ':=' Expr;
Expr       = literal | stateRef | paramRef | oldRef | unary | binary | ifThenElse | record | field;
Law        = id scope assumption* predicate;
Scope      = initial | invariant | prepost | reachability | always | eventually | deadline;
```
Typed operations: bool `not/and/or/implies`, equality on identical sorts, ordered numeric comparisons, checked add/sub/mul, selected div/mod (rounding declared; division by zero trap), conditional, bounded collection operations later. Reject unknown sorts, invalid references, ambiguous rules, duplicate field writes, invalid literal range and event payload. `old` permitted only within postconditions and refers to pre-state. `next` is distinct from current. Every operator has defined error semantics. `and`/`or` short-circuit left-to-right; evaluation failures are not false predicates. Pure expressions are total over supported domains or generate explicit definedness obligations. No unspecified overflow, silent clamping, implicit coercion or random data in evaluation.

### Numeric contract
For logic, prefer exact bounded integer minor units. Arithmetic uses checked overflow; if mathematical result exceeds declared type or range, evaluation traps and dispatch rejects without state or effect changes; a required safety law includes absence of traps on reachable valid events. For geometry, use exact rational values in model (normalized numerator/denominator, bounded implementation or arbitrary precision dev representation). Runtime v0 can evaluate fixed-point e.g. 1/256 pt with checked arithmetic and explicit rounding; prove geometry with a conservative error bound (e.g. per-edge outward rounding ≤1/256 pt only if implementation satisfies it). Alternatively use rational interpreter for development, no native equality claim. Float abstraction must include scale, operations, finite assumptions, error budgets, NaN/infinity treatment and strict inequalities margins; unsupported nonlinear/trig operations yield `UNSUPPORTED`, no model substitution. Tests at min/max and around threshold, negative zero, division by zero, overflow, platform integer width.

## 2. Transition semantics
A model is a labeled transition system `(S,E,I,T)` with initial states I and transition relation T. Runtime model uses deterministic total policy for enabled actions; model-checker explores every admissible event and outcome. The default event handler has exactly one enabled rule or none; overlapping enabled rules are rejected unless the model declares a deterministic priority with verified ordering. Explicit nondeterministic outcomes are separate environment events, not random runtime branch selection.

For event e in pre-state s:
1. Validate ID and payload domain, event admission policy, state integrity. Out-of-domain external input -> `.invalidEvent`; never enters model silently.
2. Evaluate all relevant guards in s. Guard false means blocked; model may represent blocked events as no-op observations but must choose and document this policy. For alpha, blocked events do not create graph edges; record in runtime trace separately.
3. Evaluate RHS of all assignments and effect arguments against s (simultaneous update). Local `let` may refer to pure expressions only. Duplicate target invalid. Validate values, prospective next state, effect ID schema.
4. If any evaluation or validation fails, no state changes or external side effect. Record `.evaluationError`. Check these errors as violations of definedness during verification.
5. Atomically commit next state; enqueue effects with stable correlation ID after commit; effect execution is outside transition. A durable server adapter must atomically persist state and outbox, or state the crash-consistency assumption. Runtime-only observer assertions may abort publication in debug; they are not formal proofs.
6. Effects return declared outcome events through dispatch. Reorder, duplicate, timeout and cancellation are included where admissible. Every externally sourced value is validated. No reentrant state mutation while effect awaits.


Example swap: pre `(x=1,y=2)`, updates `x:=y; y:=x`, post `(2,1)` not `(2,2)`. Guard false should not start effect. A callback for token 1 after token 2 became active must be ignored or routed to explicit reconciliation policy.

### State/domain/reachability
Stable canonical state encodes all future-relevant fields. State equality includes clocks/tokens that influence future behavior. Runtime allowed domains may be larger than exploration domains: report exact bounds and never call smaller exploration exhaustive over all runtime inputs. Exploration of finite complete reachable graph checks initial invariants and all accepted transitions, including traps. BFS visited set uses full canonical equality with hash only as index. Parent pointer and deterministic sorted event enumeration produce shortest trace in event count (within model and exploration algorithm). A budget cutoff is `BOUNDED` only if a named bounded claim completed; incomplete bounded search is `TIMEOUT` or `UNKNOWN`. `PROVEN` on exhaustive graph requires frontier exhausted and declared model scope.

## 3. Time, animation and interruption
- Model clock monotonic integer ticks (ms or chosen quantum) for event ordering; continuous trajectory parameter u in exact [0,1] within each segment, not equal to tick enumeration. Explicit start time, duration >0 for normal segments, zero for reduced-motion snap. Use clamp only as declared semantics.
- `Linear(a,b,u)=a+(b-a)u`; `easeInOut` may use a documented polynomial `3u²−2u³` for MVP (not Apple timing curve equivalence). A new target during animation samples old presentation value at interruption and starts new segment at that value. Continuity law C0; velocity continuity not guaranteed. Explicit snap exception. Cancel/complete events carry generation, obsolete completion ignored. Clock jump or pause defined in adapter; model deadlines measured in active logical time with assumptions. Real device timing/frame rate is measured, not proved.
- State phase hidden/entering/shown/exiting; input policy is phase/logic-dependent, not visual opacity. Completion occurs after logical duration under tick fairness. OS suspends app -> no wall-clock liveness claim. Reduced-motion mode may complete atomically; rules on input and final state still apply.
- Continuous path proof: for linear or monotone easing, bounds follow endpoints; for polynomial use exact extrema or sound interval subdivision/SMT. For springs unsupported unless sound bounds supplied. Frame samples do not establish universal trajectory. Collision rule must distinguish touch permitted from strict separation and include transformed geometry if supported.

## 4. Layout semantics
Model axis-aligned rectangles with nonnegative dimensions, explicit coordinate space, insets and content box. `contains(A,B)` means `Ax ≤ Bx ∧ Ay ≤ By ∧ Bx+Bw ≤ Ax+Aw ∧ By+Bh ≤ Ay+Ah`. Touch targets refer to declared hit rect, not painted frame. Occlusion/visibility separate from intersection; support only declared z-order and rectangular hit policy; arbitrary masks, text shaping, clipping, transformed coordinates outside subset. Model environments include width/height ranges, safe insets, orientation/category, locale metrics and keyboard state. Bounds on intrinsic text size are assumptions obtained/checked by adapter, not Apple semantics. For controlled layout, pure sizing/placement evaluator outputs frames consumed by native `Layout`. For observed layout, record actual frames for sampled environments and mark `TESTED`.

## 5. Event fairness and liveness
Safety `AG P` means P every reachable state; a deadlock may be legitimate terminal. Existential recovery `AG(nonterminal ⇒ EF terminal)` is weaker than universal liveness `AF terminal`. A fair scheduler assumption can exclude infinite starvation only if stated and validated at composition; use SCC analysis for finite graphs and fairness constraints. Without eventual effect completion/timeout or user input, do not assert inevitable progress. Deadline `request ⇒ completed ≤ D` assumes clock progress and bounded service response if needed; cancellation may satisfy recovery by explicit definition. Report scope and fairness IDs.
