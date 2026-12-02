# Typed IR

`FiniteModel<State, Action>` represents ordered finite domains and a validated
transition table with implicit stuttering. `FiniteProjections` attaches ordered
scalar and Boolean field bindings to states. The modal runtime and explorer
both use the projection interpreter.

- Scalars support binary64 constants, typed reads, addition, subtraction,
  multiplication and conditional selection.
- Boolean expressions support constants, typed reads, conjunction, disjunction,
  negation, equivalence and scalar comparisons.
- Scalar bindings can read previously bound scalars. Boolean bindings can read
  declared states and scalars. Validation rejects duplicate, missing, forward and
  circular field reads, including those in unused branches.
- A law can read source state and fields. Edge laws can also read the action and
  target state and fields. Fixed-action path laws read both endpoints after
  running their declared action sequence.

## Canonical artifacts

`vung export modal` emits compact UTF-8 JSON with sorted object keys. The model
schema and semantics versions are explicit. Transition rows are normalized to
state and action domain order. Domain and expression operand order is retained.
Scalar constants use 16 lowercase hexadecimal digits for the IEEE 754 binary64
bits, preserving signed zero. Stable modal symbols use raw string identifiers.

Candidate and native replay files must match their canonical encoding, with an optional
final newline. Decoding rejects unknown tags and noncanonical data. Validation
rejects unsupported versions, out-of-domain reads and nonfinite values.
SHA-256 identifies the model, law and assumptions independently. Replay
recomputes all three and checks the witness through the Swift runtime.

The optional handover report and trace use the v0.1 interchange schemas. The
trace identifies its canonical model sidecar by digest. See the
[interchange contract](../schemas/README.md) for field mappings and replay.

## Planned extensions

Additional numeric sorts, simultaneous assignment, effect requests and source
locations are outside this fragment. An implementation change that alters
stuttering, arithmetic or expression semantics requires a new semantics version.
