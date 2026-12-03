# 05 · Runtime, SwiftUI, AppKit and Swift server integration

> Imported from the Vung design handover v0.1 (written 2026-12-02, before the implementation). It is the
> proposed design and the reference for what "the plan" means. Diagrams and links to files outside this repository
> are omitted. For what is actually built, read [the comparison](../HANDOVER.md).

## Runtime ownership
Use a serial actor or `@MainActor` store. State is private; immutable snapshots carry revision and model digest. Public dispatch accepts typed event, validates domain, evaluates transition synchronously with no await inside commit, publishes snapshot and hands committed effects to adapter. Do not expose mutable model state via a SwiftUI Binding setter; setter dispatches an event. Effects may suspend independently, but completion dispatch happens serially. Use injected deterministic logical clock and effect driver for replay. Runtime logs include event, outcome (accepted/blocked/invalid/trap), before/after digest, emitted effect IDs, correlation ID and tick. Production logs redact sensitive values; replay fixtures are synthetic. No unbounded recording by default.


```swift
// Proposed integration sketch
@MainActor final class CheckoutStore: ObservableObject {
    @Published private(set) var snapshot: CheckoutSnapshot
    private let engine: Runtime<CheckoutModel>
    func send(_ event: CheckoutEvent) {
        let result = engine.dispatch(event) // no await here
        snapshot = result.snapshot
        for effect in result.effects { schedule(effect) }
    }
    // schedule executes outside dispatch and submits outcome with original token
}
```

### SwiftUI controlled mode
- Render read-only projection from snapshot. `.disabled`, `.allowsHitTesting`, focus and visible state come from same state predicate. Ensure event guards are authoritative even if OS delivers stale taps. `onAppear`, sheet dismissal, back gesture and scene lifecycle are modeled input events; reject forbidden transition and reconcile actual UI. For critical modal prefer controlled overlay instead of a native sheet with opaque transition. Native sheet may be used in observed mode with explicit conformance and documented system behavior.
- Controlled `Layout` invokes the shared frame evaluator; `sizeThatFits` and `placeSubviews` must use compatible proposals, measured child bounds and coordinate space. Use environment checks: safe area, Dynamic Type, locale, orientation, keyboard, RTL; intrinsic sizes outside assumption -> fallback or recorded failure. Native accessibility focus/VoiceOver verified only through concrete tests. Layout proof covers modeled hit rectangle, not actual gesture routing.
- Motion uses model's logical progress and evaluated transform/opacity. Avoid implicit platform interpolations: `Transaction` disables animation for model-projected updates; update display through frame clock or custom animation with demonstrable evaluator equivalence. Render timing and jank are measured. Clock suspension policy: pause logical clock or explicitly advance/reconcile; never assert device real-time deadline from active model clock. Reduced motion is explicit environment event.
- Instrument actual layout frames and accessibility identifiers; record displayed vs expected state/revision; compare with declared tolerance and fail conformance on divergence. Separate test report from proof report.

### macOS
AppKit/SwiftUI window width, minimum content size, menu command, keyboard focus, split-view drag are event adapters. Focus restore may fail due to OS responder behavior; model requests focus, adapter observes actual focus, reports conformance and fallback. Menu commands disabled by model but still guard dispatch. Window resize can interrupt animations; preserve current presentation value then retarget; if new container invalidates safe geometry, use explicit snap/fallback exception. Test with multiple window widths, Dynamic Type if supported, dark mode, key commands, VoiceOver and reduced motion. Do not claim tested without actual macOS runner.

### Swift server
For production Vapor/NIO or similar, adapter translates authenticated HTTP request to typed event; validates IDs, integer quantity, idempotency key. A per-process actor does not serialize multi-instance service. Persist state using DB transaction with row locks or serializable isolation, unique idempotency constraint and atomic outbox. Read relevant rows, run deterministic model under transaction, persist next snapshot/outbox in same transaction, commit, then deliver effects at-least-once with idempotent consumers. Handle serialization failure by retrying whole transaction; never deliver effects before commit. Trace/operation IDs persist across retries; response replay for same idempotency key and request digest, conflict for mismatch. External payment/refund and DB failure are outside proof except explicit contracts and integration tests. Isolation, crash recovery, data migration and auth must be independently verified/tested.

### Error and policy mapping
Blocked event: no effect, typed business rejection or intentional no-op; invalid event: client validation failure; evaluation error: fail closed, telemetry and CI violation on reachable valid event. `UNKNOWN` proof is build/release decision, not runtime permission. Runtime monitor can assert or emit diagnostics but should not crash a production UI for out-of-model environment; choose safe fallback, log, and surface no guarantee. Server fail closed for invalid state or failed authorization. Never silently fall back to arbitrary state mutation.

### Threat model and build binding
No secrets in proof/model examples. Reject untrusted IR exceeding size/depth/budget; schema validation first, no code execution from JSON. Pin dependency versions; verify proof/model digest and trusted toolchain in CI. Avoid ability to edit generated model or dispatch alternate unverified implementation without detection. For shipping build, embed verified model/manifest digest, compare on startup or build audit; release logs link app build ID to evidence. Platform runtime integration still requires tests; this is not an OS security sandbox.
