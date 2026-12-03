# 07 · Incremental and compositional verification

> Imported from the Vung design handover v0.1 (written 2026-12-02, before the implementation). It is the
> proposed design and the reference for what "the plan" means. Diagrams and links to files outside this repository
> are omitted. For what is actually built, read [the comparison](../HANDOVER.md).

## Avoid global cross-product
State complexity depends on reachable states, branching and constraints, not just lines of code. Six independent 100-state components have up to 100^6 joint combinations; local exploration is 600 states but cannot prove arbitrary joint properties. Prove local contracts, validate assumptions and interface obligations. Use cone-of-influence slicing only when sound and preserve relevant events/definedness; explicit state exploration is bounded by memory and runtime. Partial-order reduction requires independence and property preservation; implement after baseline, not as unchecked pruning. For unbounded counters use induction or sound abstraction; no truncation presented as complete.


Cache key includes canonical model fragment + law + assumptions + all transitive relevant contract hashes + semantic/IR version + backend/toolchain version + lowering version + policy/budget/options + proof digest when relevant. Source hash separate unless affects lowering. Report scope and evidence type included. Content-addressed results immutable; atomic temp→rename, lock or equivalent for concurrent writers; validate schema and digest, fail closed on corruption. CI trust: signed/attested cache or only trusted producer; untrusted PR cache cannot provide release evidence. Do not use previous `PROVEN` when affected assumption or toolchain changes. Failed/unknown may cache as diagnostics with exact policy and budget but not accepted proof. Changing implementation invalidates local evidence; dependent obligation may reuse only if verified public contract unchanged AND dependency used only abstract contract. Unresolved cycles joint-check or mark unsupported.

### Scheduling
DAG nodes = verification obligations, edges = imported theorem/contract dependencies. Topological scheduling, independent jobs parallel under memory/CPU budget. Per-law timeout, global budget, deterministic output ordering, cancellation. Preflight type/model/law validation, then quick explorer/SMT, then slower proof. Lean proof generation distinct from proof elaboration/kernel; `lake` incremental artifacts useful but also bind generated theorem digest and axiom audit. Persist provenance. Explain cache hit/miss using changed inputs. A full check on fresh release toolchain remains available.

### Cache invalidation examples
| Change | Expected |
|---|---|
| Markdown typo | no semantic invalidation |
| private implementation of Payment | local obligations rerun; consumers reuse only if unchanged validated abstract contract |
| law predicate/assumptions | law and dependent theorem invalidation; spec diff gate |
| numeric semantics version | all affected model/engine results invalidated |
| timeout/depth changed | bounded/unknown result cannot be upgraded; exact key miss |
| corrupted cache or mismatching engine | reject, recompute or infrastructure failure |

### Proposed performance budgets (not measured)
Cached check <100ms for small project after load; small obligation <500ms; typical changed feature 1–5s; PR target <120s; full CI depends on model size. Treat these as stretch targets, measure first and set per-suite regression gates. Runtime 60Hz 16.67ms and 120Hz 8.33ms are entire frame budgets; target Vung evaluator p95 ≤1ms for 100 scalar tracks as starting design objective on named reference device, not guaranteed. Never use time budget to reduce required coverage silently. Benchmark plan.
