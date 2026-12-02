# Validation record

Local validation used Apple Silicon macOS 27.0.1, Xcode 27.2 (27B52), Apple
Swift 6.4.2 in Swift 6 language mode, the macOS 27.2 SDK, the iOS 27.2 Simulator
runtime, Lean 4.19.0 and Z3 5.4.1. The package declares macOS 14 and iOS 17
deployment minimums.

## Local verification

| Check | Result |
| --- | --- |
| `swift test` | 13 XCTest cases passed, including SwiftUI adapter and hosting, checkout response ordering, exact geometry, retargeting, and contrast tokens |
| `swift test --package-path Tools` | 14 XCTest cases passed with both proof tools configured, including a rejected Lean axiom a satisfiable Z3 query without replay, and the process timeout |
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
