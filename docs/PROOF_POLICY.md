# Proof and evidence policy

## Status vocabulary

There is no generic PASS and no total ordering of evidence strength.

| Status | Exact interpretation |
| --- | --- |
| PROVED | Obligation discharged under explicit assumptions by a named proof/solver trust basis; requires recorded artifacts. |
| EXHAUSTIVE | Every reachable state/action edge of the declared finite model was closed and the named finite law held. |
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

PROVED applies to the artifact the backend received. For the legacy finite
suites that artifact is a closure certificate (provenance method
`finite-closure-certificate`): the per-row law values in it are computed by the
Swift interpreter, and Lean or Z3 confirms only that the listed rows are closed
under the listed transitions with every value true. It is not a proof of the
law's meaning or of the model's transitions, and must not be presented as one.
The `guarded-v1` suite has no backend lowering and reports UNSUPPORTED.

Native and unit tests produce TESTED evidence. The explorer reports finite
results independently from solver and kernel runs. Missing executables and
unsupported toolchain versions stay visible.

## Acceptance and exit behavior

`check` exits 0 when each selected law is EXHAUSTIVE or PROVED, 1 when any law is
REFUTED, and 2 for inconclusive or unsupported results. Invalid syntax and
malformed inputs exit 2 with an error on stderr. `replay` exits 0 after reproducing
the recorded refutation and 2 when it rejects the file. Help exits 0.

Future gates specify a required evidence class **per law**, with its assumptions
and scope. TESTED must not satisfy an unbounded proof gate. BOUNDED can satisfy
only an explicitly bounded gate. A suite cannot hide a refutation or missing
evidence behind a successful aggregate. Cache reuse preserves the original
status and provenance; it does not upgrade it.

## Proof integrity

- Use pinned Lean 4.19.0 and its bundled libraries. Record the actual Z3 version and invocation options.
- Keep theorem statements, model/law hashes and assumption sets bound together.
- Reject `sorry`, `admit`, unauthorized axioms and hidden unsafe proof shortcuts.
  Current Lean artifacts must have an empty transitive axiom audit.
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
