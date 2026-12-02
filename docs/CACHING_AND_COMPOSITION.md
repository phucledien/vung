# Incremental verification and composition

`vung check modal --all --changed` and `vung check checkout --all --changed`
reuse complete finite explorer reports whose semantic identity matches. A report
states whether the lookup hit or missed. `vung audit modal` recomputes all selected
laws and compares available cached counts and statuses. `--fresh` bypasses cache
reads and writes. No external solver result is reused by the local cache.

## Identity and integrity

Each explorer cache key includes the model, law and assumption hashes, schema,
semantics and explorer version, and both exploration bounds. A model change
invalidates any law using that model. A law-only change invalidates its own key.
Entries store a checksum of their canonical report. Corrupt or incomplete entries
become misses. Local files are written atomically and are assumed to be under
the control of the current user.

## Composition

The obligation graph rejects missing and circular dependencies and computes the
transitive effects of changes. The exact panel theorem depends on the weighted
linear motion theorem. The CLI reruns the dependency and includes its artifact
hash before it attempts the panel obligation.

In Swift, `ContainedPanelMotion` checks that both endpoints fit, have the same
dimensions and are representable by the exact numeric primitive. A missing
assumption rejects the composition at construction. Runtime correspondence to
the mathematical model is covered by Swift tests and remains part of the trust
boundary.

Run `vung benchmark` to measure 10, 100 and 1,000 independent modal obligations.
Cold includes local writes and warm includes checksum validation. Fresh bypasses
the cache. These synthetic obligations use a small model and do not predict
solver performance on larger workloads.
