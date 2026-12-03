# 06 · CLI, artifacts, diagnostics and CI

> Imported from the Vung design handover v0.1 (written 2026-12-02, before the implementation). It is the
> proposed design and the reference for what "the plan" means. Diagrams and links to files outside this repository
> are omitted. For what is actually built, read [the comparison](../HANDOVER.md).

## Commands (proposed)
| Command | Behavior |
|---|---|
| `vung init` | scaffold law manifest, agent docs and local tool config; no destructive overwrite |
| `vung export --target Checkout` | emit canonical IR, source map, digests; validate types |
| `vung check --all [--fresh]` | discharge all required obligations; fresh skips evidence cache |
| `vung check --changed` | determine changes from explicit base revision or last validated manifest |
| `vung check --affected --base SHA` | changed closure over dependency graph; safe full fallback if graph incomplete |
| `vung prove --pending` | generate pending Lean theorem files; optional agent proof generation external to verifier |
| `vung replay TRACE` | validate matching model/law hashes, replay accepted events and show first violation |
| `vung audit --proofs` | check theorem statement, transitive axioms, artifact provenance |
| `vung audit --spec-diff --base SHA` | compare semantic law, domain, assumptions, trust policy and coverage changes |
| `vung cache explain LAW_ID` | list cache inputs and reason for miss/invalidation |
| `vung benchmark --suite NAME` | release-mode measurement, raw samples, machine metadata |

Exit codes: 0 required policy met; 1 violation or unmet required evidence; 2 invalid configuration/model/schema/arguments; 3 infrastructure failure; 4 unapproved spec diff; 5 replay mismatch; optional report still written on failure. A solver timeout is status TIMEOUT and strict policy exit 1, not a crash. Reports deterministic order by law ID, timestamps metadata only. No aggregate success if required law missing. stdout JSON with `--format json`; stderr human progress; `--report PATH` writes atomically.

## Artifact contract
The included report schema and trace schema are draft 2020-12. Stable statuses, evidence kinds, scope and digests. Digests are SHA-256 over canonical semantic representation, not formatting; source locations may be separate hash. Model hash includes semantics version, primitive contract versions, domain/initial state/effects. Canonical key sort; arrays ordered where order semantic; normalized rational, integer as exact string when precision risk; no NaN, infinity or ambiguous -0. Define canonicalization and test cross-language vectors before production. JSON report and trace reference same model/law digest. JSON timestamps ISO-8601, duration ms numeric. Scope includes state bounds, depth, reachable count, assumptions, fairness and search completeness. Trace contains synthetic event payloads, state snapshots/digests, and violated law. Minimal means shortest in accepted event count if BFS completes to first failure; do not claim global minimality over unmodeled domains or abstract witness. A model mismatch cannot replay silently.

### Example diagnostics
```text
FAILED checkout.staleResult (EXHAUSTIVE_EXPLORER; 4-event witness)
  model: checkout@sha256:…  law: specs/checkout.laws.swift:24:5
  [0] tapPay(1) → pending=1, commits=0
  [1] timeout(1) → pending=nil, commits=0
  [2] retry(2) → pending=2, commits=0
  [3] success(1) → commits=1  // stale result accepted
  Expected: old.activeToken != event.token ⇒ commits unchanged
  Replay: vung replay fixtures/stale-result.json
```
See fixture for machine-readable illustration, with synthetic digests explicitly labeled. The sample JSON is not verifier-generated.

## CI / agent loop
1. Resolve/pin Swift/Lean/Z3 versions and trusted primitive artifacts; capture base commit and approved spec manifest. Check unauthorized spec diffs and model boundary bypass lint.
2. Build runtime-only targets on supported Apple/Linux matrix, unit and differential tests. Export canonical IR, type-check and verify. Execute changed checks locally and all required cached checks on PR; fresh independently on release/nightly according to cost.
3. Check required statuses by policy and audit proof axioms; collect JSON, failure traces and logs as CI artifacts. Run platform conformance tests and server integration separately. No secrets in artifacts. Fail if report references wrong commit/model hash or expected law missing.
4. On failure agent receives structured result, makes bounded fix-forward patch, reruns affected checks. Protected spec change is separate approval; human release signoff per policy. Record timeouts and unsupported coverage explicitly.

Example workflow skeleton (illustrative):
```yaml
jobs:
  runtime:
    strategy:
      matrix: {os: [ubuntu-latest, macos-latest]}
    runs-on: ${{ matrix.os }}
    steps: # pin toolchain and actions in real CI
      - run: swift test
  verify:
    runs-on: ubuntu-latest
    steps:
      - run: vung audit --spec-diff --base "$BASE_SHA"
      - run: vung check --all --report report.json
      - run: vung audit --proofs
  apple-conformance:
    runs-on: macos-latest
    steps:
      - run: ./scripts/test-apple-examples.sh
```
Production workflow must include checkout, pinned actions, credentials with least privilege, artifacts even on failure, and proper dependencies. No remote workflow is installed by this handover.
