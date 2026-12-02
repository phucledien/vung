# Proof and evidence policy

## Status vocabulary

There is no generic PASS and no total ordering of evidence strength.

| Status | Exact interpretation |
| --- | --- |
| PROVED | Obligation discharged under explicit assumptions by a named proof/solver trust basis; requires recorded artifacts. Not emitted by this starter. |
| EXHAUSTIVE | Every reachable state/action edge of the declared finite model was closed and the supported state invariant held. |
| BOUNDED | All cases in the named finite depth/domain were checked; unexamined cases remain. |
| TESTED | Named executable tests or observations passed on stated samples/platforms. |
| REFUTED | A concrete counterexample to the named property was found. |
| UNKNOWN | No conclusion; e.g. state budget exhaustion or solver unknown. |
| TIMEOUT | Execution exceeded its time budget. No success implied. |
| UNSUPPORTED | Required construct/backend is not implemented or not supported. |
| ERROR | Invalid configuration, malformed artifacts, process failure or internal error. |
| NOT_RUN | No execution evidence was collected. |

PROVED must distinguish `lean-kernel` from `smt-solver-trusted` (or a separately
checked certificate) in provenance. An SMT `unsat` answer without a replayable
encoding, version, options and explicit trust basis is insufficient. EXHAUSTIVE
is a finite-domain result, not a weaker spelling of an unbounded theorem.

The enum defines the full planned vocabulary. Current explorer paths emit only
EXHAUSTIVE, BOUNDED, REFUTED, UNKNOWN and ERROR. Backend stubs emit UNSUPPORTED.
Native/unit test results are described as TESTED in documentation, not merged
into the CLI model report. TIMEOUT handling and proof backends are not implemented.

## Acceptance and exit behavior

The current `check modal` command exits 0 only for EXHAUSTIVE (or future PROVED),
1 for REFUTED, and 2 for inconclusive/unsupported/error results. Help exits 0.
Invalid syntax exits 2. Startup exceptions currently emit an ERROR diagnostic on
stderr rather than a JSON report; a uniform error envelope is future work.

Future gates specify a required evidence class **per law**, with its assumptions
and scope. TESTED must not satisfy an unbounded proof gate. BOUNDED can satisfy
only an explicitly bounded gate. A suite cannot hide a refutation or missing
evidence behind a successful aggregate. Cache reuse preserves the original
status and provenance; it does not upgrade it.

## Proof integrity (future backend requirement)

- Pin Lean, libraries and Z3 versions and record invocation options.
- Keep theorem statements, model/law hashes and assumption sets bound together.
- Reject `sorry`, `admit`, unauthorized axioms and hidden unsafe proof shortcuts.
  Audit imported theorem dependencies; text search alone is insufficient.
- Replay Lean proofs with the kernel and record trusted axioms. Record SMT
  encodings and countermodels; replay counterexamples in reference execution.
- Process exits, timeouts, unknown and unsupported constructs fail closed.
- A stale/corrupt artifact is not evidence. Fresh audits bypass result caches.

## Composition and release claims

Primitive guarantees need numeric/semantic preconditions. Discharge them for
each instantiation; check environmental interference and joint invariants. Two
correct components can compose incorrectly. Releases must expose exclusions,
assumptions and current native test matrix alongside any guarantee statement.
See [trust boundaries](TRUST_BOUNDARIES.md) and
[composition](CACHING_AND_COMPOSITION.md).
