# VungLean

Use the Lean backend to kernel-check a generated finite certificate or a supported arithmetic theorem. The Tools package invokes Lean 4.19.0 from `PATH` or the executable supplied in `VUNG_LEAN`. Run from the repository root.

```sh
swift run --package-path Tools vung check modal --law modal.valid-state --backend lean
swift run --package-path Tools vung prove primitives --backend lean --artifact-dir .vung-cache/lean
```

The first command explores the finite graph, then emits a theorem about the evaluated certificate if the graph closed. The certificate generator and its evaluation of the Swift IR are part of the trust basis. The primitive command instead checks natural-number weighted interpolation and rectangle bounds under the listed assumptions.

The report identifies the emitted `.lean` file, SHA-256 and tool version. Acceptance checks the kernel result and the printed axiom dependencies for `vungProof`. A missing or incompatible tool yields `UNSUPPORTED`. Use `--timeout` to set a per-process time budget in seconds. [Pinned toolchain](../../lean-toolchain) · [Proof policy](../../../docs/PROOF_POLICY.md) · [CLI guide](../VungCLI/README.md)
