# Starter validation

Local validation date: 2026-12-02 (Asia/Ho_Chi_Minh).

Environment: Apple Silicon macOS, Apple Swift 6.4.2, Swift language mode 6,
macOS SDK 27.2. Minimum declared deployment targets are macOS 14 / iOS 17;
deployment declarations are not proof of a tested platform matrix.

## Observed checks

| Check | Result |
| --- | --- |
| Root `swift test` | 8 XCTest cases passed; includes adapter replay and native NSHostingView smoke |
| Tools `swift test` | 4 XCTest cases passed; includes mutant counterexample replay, initial failure and budget handling |
| `vung check modal` | EXHAUSTIVE: 6 reachable states, 18 edges; modal.valid-state only |
| CLI contract script | 10 cases passed, including Lean/Z3 UNSUPPORTED and invalid-command exits |
| Production dependency / documentation link checks | Passed; 19 local links resolved, no production-to-tools dependency |
| Native modal demo build | Passed after correcting StateObject initialization |
| Git whitespace | Checked before commit |

Local builds use scratch directories under `/private/tmp/vung-*-build` to keep
build artifacts out of the repository. The first restricted attempt could not
write the compiler cache; rerunning with normal compiler-cache access succeeded.
This was an environment access issue, not a source failure.

## Limits and planned work

The native smoke test hosts a Text view, not a measured modal UI. The actual demo
is compile-checked only unless separately recorded. iOS Simulator and native
geometry/input/accessibility tests have not run. Linux and macOS are configured
in CI; remote execution is reported separately after an actual workflow run.
See the repository's Actions tab for commit-specific results. Local success
alone does not imply remote CI success.

Lean/Z3 are unsupported stubs. No theorem, numeric proof, continuous-time proof,
incremental cache, general DSL or runtime correctness proof is included. The
finite modal invariant is the only obligation checked by the CLI. No license is
selected. These are explicit roadmap decisions, not silently passing checks.
