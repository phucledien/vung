# Typed IR

Two representations exist while the code migrates. `guarded-v1` is the target. The finite table is legacy and pending removal. [Execution semantics](SEMANTICS.md) · [Plan](../PLAN.md)

## guarded-v1

`VungIR.ModelSpec` describes a model as data. `Model.init` validates it and makes it executable. `VungLaws.Law` describes a requirement as data over the same fields. [VungIR guide](../Sources/VungIR/README.md) · [VungLaws guide](../Sources/VungLaws/README.md)

### Model document

`vung export checkout-guarded` prints the checkout as one JSON object with these keys.

| Key | Content |
| --- | --- |
| `id` | Model ID. |
| `semantics` | `"guarded-v1"`. Any other value is rejected. |
| `state` | Ordered field declarations: `id`, `sort`, `initial`. |
| `events` | Ordered event declarations: `id`, `parameters` (each `id`, `sort`). |
| `effects` | Ordered effect declarations, same shape as events. |
| `transitions` | Ordered rules: `id`, `event`, `guard`, `updates` (each `target`, `value`), `effects` (each `effect`, `arguments` with `parameter` and `value`). |

Sorts and values:

| Sort | JSON | Values |
| --- | --- | --- |
| Boolean | `{"kind":"bool"}` | `true`, `false` |
| Bounded integer | `{"kind":"int","max":3,"min":0}` | A JSON integer within the inclusive bounds |
| Finite enum | `{"cases":["standard","express"],"kind":"enum"}` | A JSON string naming one case |

Expressions:

| Form | JSON |
| --- | --- |
| Literal | `{"lit":true}`, `{"lit":1}`, `{"lit":"cart"}` |
| Field before the event | `{"state":"quantity"}` |
| Field after the event (pre/post laws only) | `{"next":"quantity"}` |
| Event parameter | `{"param":"generation"}` |
| Operation | `{"args":[…],"op":"…"}` |

Opcodes and arity: `not` (1), `and` and `or` (any number), `implies` (2), `eq` (2), `lt` (2), `le` (2), `add` (2), `sub` (2), `mul` (2), `if` (3). The Swift builders `>`, `>=` and `.!=` encode as `lt` and `le` with swapped operands and as `not` of `eq`. An object with any other key set, an unknown opcode or a wrong arity fails to decode.

One rule from the exported checkout, exactly as printed:

```json
{"effects":[],"event":"forward","guard":{"args":[{"args":[{"args":[{"state":"route"},{"lit":"cart"}],"op":"eq"}],"op":"or"},{"args":[{"lit":0},{"state":"quantity"}],"op":"lt"}],"op":"and"},"id":"cart-forward","updates":[{"target":"route","value":{"lit":"delivery"}}]}
```

### Law document

A law encodes as `id`, `requirement`, `scope` (`invariant`, `prePost` or `canReach`), `predicate`, `assumptions`, and, when present, `event` and `target`. The checkout's stale-reply law inside a replay file:

```json
{"assumptions":["At most three items and two payment attempts per order","Events are dispatched one at a time and each step is atomic","Every payment reply is an explicit event carrying the generation of its attempt"],"event":"reply","id":"checkout.stale-reply","predicate":{"args":[{"state":"active"},{"args":[{"param":"generation"},{"state":"generation"}],"op":"eq"}],"op":"and"},"requirement":"Only a reply to the live attempt may change the order.","scope":"prePost"}
```

### Canonical form and identity

The canonical encoding is compact UTF-8 JSON with sorted object keys. Array order is kept: declaration order is meaningful. `--model-file` and `vung replay` accept only the canonical bytes, with an optional final newline, so an edited file must be written back in that form. SHA-256 over the canonical model, law and assumptions gives the three digests in every report. A guarded replay file carries the model, the law, the digests, the events and the violating state, so it is self-contained.

### Not yet in guarded-v1

No JSON schema or golden serialization file exists for this format. Source locations, records, optionals, rationals or fixed-point values, division, time and derived fields are not part of it. The full list is in [what guarded-v1 lacks](SEMANTICS.md#what-guarded-v1-lacks). A change to dispatch, arithmetic or expression meaning requires a new semantics version.

## Legacy: finite table and projections

The rest of this document describes `finite-table-v0` and `finite-projections-v1`. They are pending removal and nothing new should be built on them.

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

### Canonical artifacts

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

The optional `--report` file and its trace use the v0.1 interchange schemas. The
trace identifies its canonical model sidecar by digest. See the
[interchange contract](../schemas/README.md) for field mappings and replay.

### Limits of the legacy fragment

Fields on events, guards, simultaneous assignment and effect requests are
outside this fragment; `guarded-v1` provides them. An implementation change that
alters stuttering, arithmetic or expression semantics requires a new semantics
version.
