# VungSMT

Ask whether a counterexample exists in the supported constraint fragment. The development CLI locates Z3 on `PATH` or uses the absolute path in `VUNG_Z3`. Run from the repository root.

```sh
swift run --package-path Tools vung check modal --law modal.containment --backend z3
swift run --package-path Tools vung prove primitives --backend z3 --artifact-dir .vung-cache/smt
```

For a finite law, Tools first explores the graph and then encodes the evaluated closure certificate as an integer query. For the standalone motion and rectangle obligations it generates exact-real queries. The rectangle query assumes a zero-origin viewport, fixed nonnegative dimensions, contained endpoints and progress in [0, 1].

Inspect the report's emitted `.smt2` path, artifact hash, solver version and assumptions. An `unsat` answer yields `PROVED` with trust basis `smt-solver-trusted`. A satisfiable backend query without validated replay yields `UNKNOWN`. A missing tool yields `UNSUPPORTED` and a timeout yields `TIMEOUT`. [Solver adapter](Z3Backend.swift) · [Proof policy](../../../docs/PROOF_POLICY.md)
