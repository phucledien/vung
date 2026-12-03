# 04 · Domain module contracts and API design

> Imported from the Vung design handover v0.1 (written 2026-12-02, before the implementation). It is the
> proposed design and the reference for what "the plan" means. Diagrams and links to files outside this repository
> are omitted. For what is actually built, read [the comparison](../HANDOVER.md).

All snippets here are proposed APIs, not compilable Vung. `Model`, `Expr<T>`, `StateKey<T>`, and `LawSet` are shared, domain packages add vocabulary and builders rather than independent engines. Use value types and immutable IR; runtime side effects are explicit.

## VungCore / VungIR / VungLaws
Input: typed declarations, source IDs, law manifests. Output: validated immutable graph, typed law predicates and canonical bytes. Fail on unknown opcode, duplicate identity, incompatible semantics version, ill-typed expressions, invalid domains. Example:
```swift
let balance: StateKey<Money> = m.state("balance", initial: 100_00)
let amount: EventParameter<Money> = withdraw.parameter("amount")
m.on(withdraw) { t in
    t.require(amount > 0 && amount <= balance)
    t.assign(balance, balance - amount)
}
// Separate spec:
Invariant("wallet.nonnegative", balance >= 0)
```
This operator syntax constructs `Expr<Bool>`, not `Bool`. If using Swift operators with short-circuit syntax, implement explicitly supported DSL overloads/builders; never use ordinary host `if` to inspect symbolic values. `Money` is checked integer minor units, not Float. Output expected: model digest, transition graph, nonnegative invariant; unsafe mutation missing second guard yields a negative result for 100 → withdraw 150, assuming allowed domain. A range type forbidding negative state may yield a definedness violation instead. Both must be rejected.

## VungLogic
Exports checked arithmetic, bounded value, exclusive selection, finite stack/map (later), idempotent transition, pre/post/invariant patterns. Guarantees use typed primitive contracts, not naming conventions. Example inventory quantity 2; reserve(1) gives 1, release(1) gives 2; reserve(3) blocked. A product-level law may require conservation across pending and committed reservations, not merely nonnegative available count. Expected: prove preservation for each transition and base; runtime traps are separately checked. Inputs outside declared domain produce structured error. No arbitrary Swift callback in verified expression.

## VungFlow
Exports typed routes, guarded transitions, controlled back/dismiss, modal phase, recovery and temporal law builders. Example authentication: `signedOut → login → signedIn → home`; expired session forces login and clears protected stack. Laws: protected route implies authenticated; each nonterminal route can reach login/home; back cannot underflow. Example unsafe `deepLinkProfile` bypasses authentication; shortest witness `[deepLinkProfile]`. Distinguish existential recovery from universal progress, with fairness explicit. Flow model does not automatically know native navigation implementation; adapter reports actual route/focus and tests conformance.

## VungLayout
Exports `RectExpr`, `InsetsExpr`, `LayoutEnvironment`, axis-aligned geometry predicates, verified stack/overlay/flex subset, hit rectangles. Example two buttons require each width≥44, padding 16×2, gap 8, intrinsic widths 140 and 160; total required 340. Width 320 gives counterexample if fixed widths, fallback vertical stack or adaptive widths. Law is valid over declared width 320–430 and intrinsic size bounds if fallback uses same verified evaluator. Native text measurement outside proof unless bound contract holds. Do not equate no overlap with visibility or hit-test correctness.


## VungMotion
Exports curve AST (`linear`, `smoothStep` polynomial), segment, clock, generation, `RetargetPolicy`, continuous bounds and completion obligations. Example button x from 0 to 280, width 44, viewport 320 → endpoint overflow 4; end x≤276 required. An overshoot curve with safe endpoints can violate mid-flight: x(u)=240+20u+120u(1−u), at u=.5 x=280, right=324. Linear 240→260 stays safe. Expected witness time 150 ms in duration 300; solver may find a different valid witness. `retarget(currentPresentationValue)` preserves C0; velocity continuity separate and not claimed. Reduced motion explicitly snaps to target. Native compositor interpolation not automatically modeled.


## VungConcurrency
Exports typed request token, controlled logical scheduler, effect outbox, generation guard, cancellation, single-flight/idempotency contracts. Example search query A token 1, then B token 2, completion A arrives late; only token 2 may update results. Must model late completion after cancel, duplicate, timeout, retry, actor reentrancy. Bounded task count and token ranges declared. Runtime uses actor/serial executor for atomic model dispatch, not `Task` scheduling proofs. Tokens must not wrap/reuse while an earlier event can arrive; production uses checked generation or unique nonreused ID, abstraction documents relationship. Effects outside model require contracts. Local single-flight does not guarantee remote exactly-once.

## VungSwiftUI and native adapters
Two modes: (1) controlled binding/geometry/motion uses exact model and runtime projection, and records native conformance; (2) observe-only captures concrete actual geometry, availability, navigation/accessibility and frames. The second is TESTED, not PROVEN. Use `ViewModifier` IDs, public `Layout`, measured frames/preferences, `accessibilityIdentifier`, UI tests and controlled time injection. Layout and motion adapters must disable unintended implicit animations, reconcile actual platform dimensions, and handle environment outside verified domain with safe fallback or explicit out-of-scope. See runtime chapter.

## Shared primitive requirements
| Primitive | Precondition | Proven property target | Native/runtime caveat |
|---|---|---|---|
| BoundedValue | valid lower/upper, initial in range | every accepted update stays in range | rejected update observable |
| LinearMotion | u in [0,1], representable endpoints | lies between endpoints | quantization error margin |
| SafeStack | finite capacity, explicit empty behavior | no underflow, valid size | UI back must dispatch |
| GenerationGuard | unique live token | old outcome cannot mutate current generation | external cancellation still advisory |
| SingleFlight | declared lifecycle and completion domain | at most one local active slot | not external exactly-once |
| ExclusiveSelection | finite ID universe | at most one selected | native selection binds to model |

Every primitive ships semantic spec, proof or exhaustive scope, property tests, unsafe mutant, runtime conformance test, versioned contract hash and source map. See [verification](03-verification.md).
