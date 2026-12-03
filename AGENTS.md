# Agent instructions

## User requirement

**Always obtain the user's confirmation before running `db:push` or any database
migration.** This applies to local, test, CI, preview and production databases.
No database operations are needed for the current project.

## Working rules

- Read README.md, PLAN.md and the relevant specification before changing code.
- Inspect git status and preserve work you did not create. Never force-push or
  replace an existing repository to simplify setup.
- State the requirement/law first. Do not weaken a law, add assumptions, shrink
  a checked domain, or remove a negative fixture just to obtain a green result.
- Specification changes must be explicit, with a reason and owner review; agents
  may propose them but cannot silently approve their own semantic weakening.
- Keep application transitions in executable IR. No duplicate SwiftUI reducer.
- Write new models and laws in VungIR and VungLaws (`guarded-v1`). Nothing new
  goes on FiniteModel, FiniteLaw or FiniteProjections; they are pending removal.
- Preserve independent Logic/Layout/Flow/Motion product selection. Production
  dependencies must never reach Tools, Lean, Z3, proof search or process execution.
- Unsupported, timeout, unknown, missing or stale evidence must remain visible.
  A successful test is TESTED, finite closure EXHAUSTIVE; neither is a Lean proof.
- Follow docs/SPEC_POLICY.md and docs/PROOF_POLICY.md. No `sorry`, `admit`, new
  unreviewed axioms, or imported trust shortcuts in accepted future proof artifacts.
- Do not expose secrets in commits, reports or CLI output.

## Required checks for relevant changes

```sh
swift test
swift test --package-path Tools
swift run --package-path Tools vung check modal
swift run --package-path Tools vung check checkout-guarded --all
swift build --package-path Examples/Modal/App
python3 scripts/check_structure.py
```

When editing CLI behavior also run `python3 scripts/check_cli.py`. For Apple UI
changes run the native tests on macOS and follow docs/NATIVE_CONFORMANCE.md.
Linux skips SwiftUI tests; never report that skip as native conformance success.
Check `git diff --check`, inspect the final diff, and report actual commands,
environment, results and untested scope. Fix failures before claiming completion.
Use focused tests for semantic behavior, mutation detection and invalid inputs;
avoid tests that merely restate implementation line by line.
