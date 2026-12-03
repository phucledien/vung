# Validation record

## Guarded IR run · 2026-12-03

Branch `feat/guarded-ir`. Apple Silicon, macOS 27.0, Apple Swift 6.4 (swiftlang-6.4.0.34.1), debug build. Lean and Z3 were not installed on this machine, so no proof backend ran in this record.

| Command or observation | Result |
| --- | --- |
| `swift test` | 22 tests passed. |
| `swift test --package-path Tools` | 26 tests, 0 failures, 2 skipped. The skipped tests need Lean and Z3. |
| `python3 scripts/check_cli.py` | Passed, without `--with-proofs`. |
| `python3 scripts/check_structure.py` | Passed. 22 package guides reachable and local links resolved. |
| `vung check checkout-guarded --all` | Six laws `EXHAUSTIVE`. 120 reachable states, 294 accepted transitions and 1,266 blocked events per law (120 states × 13 admissible events). Activations: 120 for each invariant, 24 for `checkout.stale-reply`, 12 for `checkout.recover`. |
| Differential test against the legacy table | The guarded model reaches exactly the same 120 states as the finite checkout table. Edge by edge, each of the 1,560 state and action pairs of the table lands on the same state as the matching guarded event: 294 are accepted and the other 1,266 are blocked where the table stutters. [Test](../Tools/Tests/VungToolsTests/GuardedCheckoutTests.swift) |
| Mutation: drop the generation check from `reply-success` | `REFUTED` by `checkout.stale-reply` with the trace `add`, `openCart`, `forward`, `forward`, `submit`, `reply(generation 2)`. The witness replays through `ModelRuntime`. |
| Mutation: drop `quantity > 0` from `cart-forward` | `REFUTED` by `checkout.nonempty-order` with the trace `openCart`, `forward`. |
| Mutation: widen `quantity` to 0–5 and drop the limit from `add` | `REFUTED` by `checkout.quantity` itself after four `add` events. With the declared 0–3 sort the range trap fires first. |
| Mutation: remove the guard of `add` | A definedness violation after four `add` events, reported as `REFUTED` for every law. |
| `swift build` and `swift test` with `--package-path Examples/Modal/App` | Built. The AppKit geometry test passed (1 test). This example still runs the legacy table. |
| `xcodebuild … -scheme VungWorkbench_macOS -destination generic/platform=macOS CODE_SIGNING_ALLOWED=NO build` | Build succeeded. No UI test was run. |
| `swift run --package-path Examples/QuickStart`, then `vung check-model login.model.json login.laws.json --all` | Three laws `EXHAUSTIVE`: 8 reachable states, 9 accepted transitions, 15 blocked events. With the `failures` update deleted from the `lock` rule, `login.lockout` is `REFUTED` by a six-event trace that replays with `vung replay … --laws`. The quick start GIF is rendered from these results. |
| `vung check checkout-guarded --backend lean` and `--backend z3` | `UNSUPPORTED`, exit 2. No lowering exists for `guarded-v1`. |

The legacy explorer counts 1,560 edges for the same 120 states because an unlisted state and action pair stutters and is counted. The guarded explorer does not count a blocked event as an edge. This is a difference in semantics, not in behavior.

`checkout.stale-reply` was restated for the guarded semantics: "Only a reply to the live attempt may change the order." The legacy wording was "A stale reply leaves the order unchanged." The new law is at least as strong: a blocked event changes nothing by construction, and an accepted stale reply is forbidden even if it changed nothing. The restatement awaits owner review.

Not run in this record: Lean and Z3 (including `check_cli.py --with-proofs` and `vung prove primitives`), the Workbench Xcode UI tests on macOS and iOS, the iOS Workbench build, Linux, and CI on this branch. CI uses the `swift:6.0` image and `macos-15`, older than the local Swift 6.4, so the new code has not been compiled there yet.

The Workbench app and the modal still execute the legacy finite table. The guarded checkout is checked but no app runs it yet. The modal has not been ported.

## Environment for the earlier records

The records below were made before the guarded IR branch, on a different toolchain. They are kept unchanged.

Local validation used Apple Silicon macOS 27.0.1, Xcode 27.2 (27B52), Apple
Swift 6.4.2 in Swift 6 language mode, the macOS 27.2 SDK, the iOS 27.2 Simulator
runtime, Lean 4.19.0 and Z3 5.4.1. The package declares macOS 14 and iOS 17
deployment minimums.

## Handover alignment run · 2026-12-03

The local run used the Apple Silicon host and tool versions above. The Swift package suites and CLI ran in debug mode. The benchmark used a separate release build.

| Command or observation | Result |
| --- | --- |
| `swift test` | 13 tests passed, including the SwiftUI store and native hosting tests. |
| `swift test --package-path Tools` | All 19 passed with `VUNG_LEAN` and `VUNG_Z3` set to the installed tools. Covers negative token mapping, runtime replay, recovery cycles, vacuity and budgets. |
| `swift run --package-path Tools vung check modal` | EXHAUSTIVE for the validity law at 6 reachable states and 18 edges. |
| `vung check checkout --all` and `vung recover checkout` | Five safety laws closed over 120 states and 1,560 edges each. All 12 reachable pending states could reach retry or completion. |
| `python3 scripts/check_cli.py` and `--with-proofs --validate-schemas` | Native and v0.1 reports, draft 2020-12 validation, mutation replay, missing backend, injected timeout, cache integrity, and both live backends passed. The schema validator was jsonschema 4.25.1. |
| `swift build --package-path Examples/Modal/App` and `swift test --package-path Examples/Modal/App` | Demo built. The AppKit test passed at both viewport sizes with the original 0.5 pt tolerance. |
| Workbench iOS UI tests | Both tests passed on the iPhone 18 Pro simulator running iOS 27.2. |
| Workbench macOS UI tests | The app and test runner built. Xcode twice timed out while enabling desktop UI automation, including a retry with ad hoc signing. Neither test case started. The macOS interaction results below are from the prior Workbench run. |
| `python3 scripts/check_structure.py` and guide examples | Production target boundaries and local links passed. All 20 SwiftPM source guides were reachable from the overview. The Xcode Workbench also has a source guide. Thirteen standalone Swift snippets ran in a temporary consumer and the viewport snippet type-checked against the app modules. |
| Binary inspection | `nm` on the macOS and simulator app executables and their debug dylibs found no Vung verification module symbols. |
| `python3 scripts/benchmark.py` | Two warmups and 20 measured runs at a clean source revision. [Raw release samples and results](../benchmarks/README.md#recorded-release-run) |

One concurrent live Lean checkout check exited 2. The same suite passed on repeat under the original 10-second per-law budget. The per-law reason from the unsuccessful run was unavailable. The result records use their actual statuses.

To reproduce the platform tests, run the schemes from the repository root with Xcode 27.2.

```sh
xcodebuild -project Examples/Workbench/App/VungWorkbench.xcodeproj -scheme VungWorkbench_iOS -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' -parallel-testing-enabled NO test
xcodebuild -project Examples/Workbench/App/VungWorkbench.xcodeproj -scheme VungWorkbench_macOS -destination platform=macOS -parallel-testing-enabled NO CODE_SIGN_IDENTITY=- test
```

## Prior Workbench validation

| Check | Result |
| --- | --- |
| `swift test` | 13 XCTest cases passed, including SwiftUI adapter and hosting, checkout response ordering, exact geometry, retargeting, and contrast tokens |
| `swift test --package-path Tools` | 14 XCTest cases passed with both proof tools configured, including a rejected Lean axiom, a satisfiable Z3 query without replay, and the process timeout |
| `vung check modal --all` | Six EXHAUSTIVE model laws, 6 reachable states and 18 edges per law |
| `vung check checkout --all` | Five EXHAUSTIVE model laws, 120 reachable states and 1,560 edges per law |
| `python3 scripts/check_cli.py --with-proofs` | Passed canonical export, mutation replay, cached/fresh agreement, missing tools, proof artifacts, and trust checks |
| Lean and Z3 | Both checked all modal and checkout laws and both exact primitive obligations under their recorded assumptions |
| `swift build --package-path Examples/Modal/App` | Passed |
| Production dependency and symbol inspection | Both Workbench binaries and the dependency graph exclude the verification modules |
| `swift test --package-path Examples/Modal/App` | AppKit measured modal geometry at two viewport sizes with 0.5 pt tolerance |
| Workbench macOS Xcode UI suite | 2 tests passed on My Mac |
| Workbench iOS Xcode UI suite | 2 tests passed on iPhone 18 Pro Simulator with iOS 27.2 |

The native UI runs verified the checkout's late-reply flow, the motion controls,
and the design-system control size and disabled state. Logic and sampled
geometry have separate executable tests. See [native conformance](NATIVE_CONFORMANCE.md)
for scope.

Local SwiftPM used a writable scratch and compiler cache and disabled SwiftPM's
nested manifest sandbox inside the managed workspace. Xcode UI tests used the
installed Simulator and macOS desktop session.

## Synthetic explorer benchmark

One local debug run of `vung benchmark` on the same host. The benchmark repeats
a small finite modal law with distinct identifiers. It measures only the
checking and cache path after key construction.

| Obligations | Cold with writes | Warm with integrity checks | Fresh |
| --- | ---: | ---: | ---: |
| 10 | 24 ms | 5 ms | 1 ms |
| 100 | 136 ms | 43 ms | 19 ms |
| 1,000 | 1,236 ms | 364 ms | 113 ms |

For this small graph, disk access and digest verification cost more than
recomputing the obligation.

## Coverage limits

The native matrix here covers one macOS host and one iPhone simulator. Physical
iOS devices, VoiceOver focus, Dynamic Type sizes, orientation, safe-area
variation and lifecycle interruption need their own observations. GitHub Actions
is configured for macOS and portable Linux checks. This record lists the local
execution only. Full Swift interpreter refinement and physical-time rendering
remain explicit trust boundaries.
