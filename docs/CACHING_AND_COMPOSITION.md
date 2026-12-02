# Incremental verification and composition (design only)

There is no cache or dependency scheduler in the starter. Every check runs fresh.
The following is the implementation contract for Stage 4, not existing behavior.

## Obligation graph

Nodes represent laws, primitive contracts, assumptions, model fragments, backend
encodings and evidence. Directed edges record every semantic dependency. Changes
invalidate the transitive affected closure. Verify independent obligations in
parallel only after identities and resource budgets are fixed.

## Content-addressed cache key

```text
key = SHA256(canonical(
  cacheSchema, IRSchema, semanticsVersion,
  modelFragment, law, assumptions,
  transitiveContractHashes, dependencyEvidenceHashes,
  backendName, backendVersion, libraryVersions,
  compilerAndPlatformWhenRelevant, options, arithmeticMode,
  bounds, resourcePolicy, proofArtifactHashes
))
```

Include the actual elaborated semantics, not just filenames or timestamps.
Never use Swift Hasher. An entry contains its original status, scope, provenance,
checksums, logs and counterexample/certificate as applicable. Read validates all
identities and integrity; writes are atomic. Artifact loss/corruption is a miss
or error, never success. Authentication/signing for shared remote caches is an
open design decision; initially use local caches only.

Unknown/timeout entries may be stored as diagnostics but cannot satisfy proof
gates or prevent retry under a larger budget. Reusing BOUNDED evidence for a
larger domain is invalid. Fresh audit mode recomputes and compares conclusions.
Explain invalidation reasons to agents; avoid opaque cached-green reports.

## Assume/guarantee composition

A component contract `A ⇒ G` is useful only when its caller proves A. A composite
must show that surrounding transitions preserve A and do not interfere with G.
Avoid circular assumption discharge; use explicit inductive invariants or an
acyclic contract graph with justified cycles handled separately.

Example: a future linear interpolation theorem preserves scalar bounds between
endpoints under `0 ≤ p ≤ 1`. It does not imply a whole panel stays on screen.
The composition must also constrain panel size, viewport/safe area, coordinate
space, endpoint placement and numeric refinement. A route exclusivity contract
does not establish that buttons are disabled during dismissal.

Reusing primitive theorems can reduce work, but joint laws still need checking.
State explosion remains possible; no constant-time verification claim is made.

## Acceptance fixtures

Change each key input independently and assert invalidation; corrupt/truncate an
entry; compare fresh versus cached outcomes; enlarge the bound; upgrade backend
semantics; alter a transitive assumption; exercise a composition where components
pass alone but fail together. Benchmark only after these soundness checks pass.
