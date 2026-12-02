# Native SwiftUI conformance

## Evidence currently present

`SwiftUIAdapterTests` replays an interruption/open/close trace through ModelStore
and Machine, checking state equality. On macOS it also hosts a fixed-size SwiftUI
Text in NSHostingView and checks its fitting size. This is **adapter parity and
native hosting smoke evidence**, not a test of the modal's rendered geometry.

The macOS demo is a native SwiftUI executable. It uses model projections for
panel position, route and enabled state. Present/Dismiss/Tick controls deliberately
drive discrete samples without automatic animation. Compiling the demo establishes
neither interaction correctness nor visual correctness. Linux conditionally
excludes SwiftUI code; that is a skip, not conformance evidence.

## Stage 1 harness

Host the actual modal in AppKit/UIKit with fixed and adaptive viewports. Give
observations stable IDs and capture state revision, panel bounds in a shared
coordinate space, route, enabled/hit-test behavior, accessibility labels/focus,
and screenshots. Replay the same event trace through reference and native paths.
Synchronize on layout completion and model revisions, not arbitrary sleeps.

Compare geometry using a documented tolerance in logical points (initial proposal:
0.5 pt, to be validated per platform/display scale). Compare state and route
exactly. Separately exercise actual click/tap dispatch; calling store.send is not
an input-routing test. Verify that background/transitioning content cannot receive
forbidden interaction and that accessibility reflects the visible route.

Required cases: present/dismiss, repeated input, reversal at each sample, rapid
alternation, reduced motion, screen scale, safe-area changes, Dynamic Type,
orientation/resize and app lifecycle interruption. Record supported OS/SDK/device
versions and skips. iOS requires a simulator/device host and is not covered by a
macOS NSHostingView test.

## Continuous motion gate

Before continuous claims, define clock behavior, interruption/cancellation,
sampling, frame interpolation and numeric error bounds. A mathematical curve
proof must be related to the actual rendered implementation. Native frame sampling
is useful TESTED evidence; it cannot establish every real-time point by itself.

## Failure artifact

Record model/law identities, exact input trace, native platform, layout settings,
reference/observed values, tolerance, screenshots and reproducible seed. Keep
native mismatches distinct from model refutations and infrastructure errors.
