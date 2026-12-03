# 08 · Test and validation plan

> Imported from the Vung design handover v0.1 (written 2026-12-02, before the implementation). It is the
> proposed design and the reference for what "the plan" means. Diagrams and links to files outside this repository
> are omitted. For what is actually built, read [the comparison](../HANDOVER.md).

Unit tests are necessary but not sufficient. Every test records layer, scope and evidence grade. Reference fixtures are deliberately small and portable; native integration needs Apple tooling or a real database.

| ID | Suite | Positive/negative expected result |
|---|---|---|
| IR-01 | canonical/type | reordered dictionary same digest; reordered transition priority different; unknown opcode/type mismatch/duplicate ID rejected |
| IR-02 | numeric | bounds, overflow, div-zero trap; short circuit avoids unused trap; Swift integer width explicit |
| RT-01 | simultaneous update | swap succeeds; invalid RHS leaves state/effects unchanged |
| RT-02 | guards/effects | blocked action emits no effect; completion with old token ignored |
| EXP-01 | BFS | initial invariant tested; graph with cycle terminates; shortest trace deterministic; full vs cutoff distinguished |
| EXP-02 | liveness | reachable success but infinite retry -> existential pass, universal fail unless justified fairness |
| LOG-01 | primitives | bounded counter, stack empty, idempotency; mutations omit guards and fail |
| FLOW-01 | auth/navigation | unauthorized deep link fails; recoverable graph; terminal vs accidental deadlock |
| LAY-01 | geometry | exact boundary inclusive; width 320 fixed 340 fails; adaptive branch safe in declared range; floating tolerance |
| MOT-01 | continuous | safe endpoints linear pass; overshoot midflight fails; continuity on retarget, reduced-motion snap explicit |
| CON-01 | effects | stale callback, retry, duplicate, timeout, reordered completion; ABA token reuse mutation fails |
| SMT-01 | lowering | small finite model differential with explorer; SAT witness replay; UNSAT scope; UNKNOWN/TIMEOUT injection |
| LEAN-01 | proof | pinned checked primitive; theorem mismatch, `sorry`, unapproved transitive axiom, corrupted artifact rejected |
| COMP-01 | composition | contracts each pass but mismatch input domain -> fail composition; cycle rejection |
| CACHE-01 | invalidation | every key input mutation; untrusted/corrupt cache; concurrent writers; clean vs cached result equivalence |
| UI-01 | iOS | actual frame, disabled/hit-test, accessibility ID/focus, resize, reduced motion, interrupted gesture, stale event |
| UI-02 | macOS | narrow/wide window, keyboard shortcut, focus restore, panel resize mid-flight, actual reported geometry |
| DB-01 | server | simultaneous reservations across 2 processes, duplicate key same/mismatch, transaction abort/retry, crash outbox replay |
| SEC-01 | adversarial | IR size/depth caps, invalid model digest, proof sandbox, unapproved spec change, missing required law |

## Differential and metamorphic testing
For small bounded domains compare evaluator outputs, exhaustive checker and SMT/Lean-generated semantics (where supported) using a deterministic seeded generator. For each event trace, compare interpreter against generated Swift (when present), result state, blocked/trap classification and effects. Metamorphic invariants: renamed IDs with mapped law preserve result; commuting independent transitions preserve projected state; normalize rationals same semantics; linear retarget from current equals old position at boundary. Do not compare only final states: effects and trace outcomes matter. Fuzz parser and evaluator with invalid JSON, large payload, unknown operator and resource limits. Store seeds and shrinking trace. Verify numeric quantization conservatively against exact reference.

## Negative tests and spec quality
Every critical law has a deliberate mutation (guard removed, stale token check removed, wrong sign, curve changed, inconsistent assumption, event omitted, vacuous antecedent). Assert the expected status or trace, not just nonzero exit. A mutation may produce multiple violations; define primary law and acceptable witnesses. Verify that agent cannot downgrade policy, swap proof theorem, bypass runtime or remove relevant event from domain without manifest approval. Include independent reviewer check for semantic adequacy.

## Native tests
iOS: real simulator test for model-backed modal state, taps during processing, screen widths/environment, hit area and accessibility focus; inject effect driver and virtual clock, check native frame at deterministic checkpoints; separately measure real frame delivery. macOS: real window resizing and keyboard commands/focus, `NSWindow` environment/observed view metrics; run accessibility tests and manual VoiceOver checks where needed. Server: integration with pinned PostgreSQL, real unique constraints, two independently connected transactions, forced failure between commit and outbox delivery, retries and repeated response. No external customer payment or real secrets. Test unsupported OS gracefully. Native observations are TESTED, not a formal proof.

## Golden fixture policy
Fixtures contain version, model and law IDs, explicit assumptions, expected status, concrete witness or rationale. JSON fixtures in `fixtures/` are illustrative and schema-valid; reference Swift tests implement corresponding behaviors, not complete JSON IR ingestion. Future engine must normalize output and compare semantic fields (exclude elapsed times and nondeterministic metadata). Replay rejects mismatched model hash or unsupported event. Report completeness validated against approved law manifest. See reference harness for actually runnable checks.
