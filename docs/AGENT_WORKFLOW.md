# Agent development workflow

1. **Read context.** Inspect git status, AGENTS.md, relevant requirements and
   current evidence. Preserve existing work. Identify what is implemented versus
   aspirational before using any command.
2. **State intent.** Name the affected law, assumptions, observable behavior and
   desired evidence. If intent changes, propose a spec diff and request owner
   review under SPEC_POLICY.md; do not silently weaken constraints.
3. **Create a failing witness.** Add a concrete negative case or mutation that
   demonstrates the bug. Check that the intended law detects it, not merely a
   crash or unrelated assertion.
4. **Edit the executable model.** Runtime and verification consume one model.
   Extend IR capability explicitly; unsupported features remain unsupported.
5. **Run focused evidence.** Runtime/projection tests, explorer, native adapter
   tests, and supported backends as applicable. Use `check modal --all --changed`
   to reuse matching finite explorer results and `audit modal` for a fresh
   comparison. [CLI guide](../Tools/Sources/VungCLI/README.md)
6. **Inspect results.** Replay counterexamples. Investigate UNKNOWN/TIMEOUT/ERROR
   instead of hiding them. Record bounds, assumptions and tool versions. Do not
   rename TESTED or BOUNDED to PROVED.
7. **Review trust changes.** Did a new effect, numeric operation, projection,
   dependency, assumption or adapter expand the trusted base? Update the docs.
8. **Validate and summarize.** Run required checks, inspect diff/whitespace,
   explain implemented behavior, actual evidence and residual limitations.

## Starter loop

```sh
swift test
swift test --package-path Tools
swift run --package-path Tools vung check modal
python3 scripts/check_cli.py
python3 scripts/check_structure.py
swift build --package-path Examples/Modal/App
```

For a modal change, check all six laws with `vung check modal --all`, then
run the relevant mutation and replay. Each open handover ticket links to the
current implementation. [Handover comparison](HANDOVER.md)

## Evidence handoff

Record the requirement, commands, platform, per-law status, bounds, assumptions
and remaining work. Include model and law hashes from the CLI, the offending
trace or proof input, and any separate native observations. Local cache entries
carry integrity hashes and rely on a trusted local producer.

Database pushes/migrations always require user confirmation, even when triggered
indirectly through scripts. They are unrelated to this starter workflow.
