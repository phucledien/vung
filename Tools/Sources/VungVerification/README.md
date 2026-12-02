# VungVerification

Keep a law's status, assumptions and trust basis together when interpreting a report. This Tools support target defines `GuaranteeStatus`, the shared finite certificate, the backend result and the obligation dependency graph. Use the CLI to request evidence from an application model.

```sh
swift run --package-path Tools vung check modal --law modal.interaction
swift run --package-path Tools vung prove primitives --backend lean
```

Run from the repository root. The first command reports the finite explorer's outcome. The second runs the weighted motion bounds obligation before attempting the dependent rectangle containment obligation. If that prerequisite fails, the dependent obligation is `NOT_RUN`.

Inside Tools, initialize `ObligationGraph` with stable IDs and explicit dependency IDs. Construction rejects duplicates, missing prerequisites and cycles. Iterate `ordered` to check prerequisites first. Use `affected(by:)` to list a change and its transitive dependents in execution order. A finite certificate records the initial state index, reachable closure and evaluated cases used by a backend. [Primitive proof orchestration](../VungCLI/Proofs.swift) · [Evidence policy](../../../docs/PROOF_POLICY.md)
