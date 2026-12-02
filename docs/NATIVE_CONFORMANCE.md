# Native SwiftUI conformance

The package tests model-store parity and AppKit hosting. The original modal demo
also hosts its actual viewport in AppKit at 320 by 640 and 400 by 720 points.
The harness replays a trace with repeated input and reversal in both directions,
observes the SwiftUI panel in a shared coordinate space, checks each origin and
dimension at 0.5 pt tolerance, and checks that hidden states have no panel.

The Workbench's Xcode UI targets send native clicks or taps at the app. They check
checkout navigation and ignored stale responses, the motion toggle, the save
control's accessibility frame, and enabled-state changes. The tests keep a
standard Xcode result bundle with failure screenshots and accessibility dumps.

| Observation | Test target |
| --- | --- |
| Adapter parity and native host smoke | Root Swift package |
| Rendered modal geometry and route visibility | `Examples/Modal/App` |
| Checkout, motion and component interactions | Workbench macOS and iOS UI targets |

See the [validation record](VALIDATION.md) for the observed platform matrix.
Further platform coverage includes VoiceOver focus, safe-area variation, Dynamic
Type sizes, orientation, lifecycle interruptions, and screen scale. Motion tests
observe samples and actions on the recorded device and OS. They establish TESTED
evidence for those observations.
