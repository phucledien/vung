# Specification policy

## Law-first workflow

Requirements describe externally meaningful behavior before implementation.
Identify the domain, assumptions, allowed observations and exclusions. Write
laws independently of the transition algorithm; do not copy the algorithm into
a predicate and call equivalence product correctness.

A model states **how** the system behaves. A law states **what must remain true**.
A proof/check establishes their relationship under explicit semantics. A runtime
executes the model. None of these substitutes for the others.

## Reviewable specification record

Each feature specification should record:

- Stable requirement/law IDs and a plain-language requirement.
- Input/state domains, preconditions, environmental assumptions and non-goals.
- State, edge, temporal or observation property kind and mathematical meaning.
- Positive scenario and at least one meaningful negative/mutation scenario.
- Desired evidence class, backend capability and exact acceptance gate.
- Author/owner review and change history when meaning changes.

The modal's [SPEC.md](../Examples/Modal/SPEC.md) is the first record. Its
validity invariant is intentionally small; it is not the full modal contract.

## Spec lock and changes

The repository does not yet implement a cryptographic spec lock. For now the
reviewed specification in git is the baseline. A change to a law, domain,
assumption or exclusion is a semantic change even if it makes tests pass.
Separate that change in the diff, explain why the requirement changed, identify
affected evidence and obtain owner review. Agents must not self-approve weakening
a spec, bypassing a failing law, removing a counterexample or adding assumptions.

Routine implementation fixes that preserve the spec need no extra permission.
This policy does not require the user to approve every code edit.

## Prevent vacuous success

Validate that initial states exist and assumptions are satisfiable; check relevant
states/actions are reachable; ensure guards do not disable every meaningful path;
use coverage/witness checks for essential scenarios. A finite invariant can hold
because the intended feature never happens. Mutation tests should demonstrate
that each law detects the kind of bug it claims to prevent.

The starter checks an actual open/close/reversal trace in addition to excluding
invalid states. The `guarded-v1` explorer reports a law that nothing exercises
as UNKNOWN. General assumption satisfiability and reachability requirements
remain planned.
