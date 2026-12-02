# Modal vertical slice: modal-v0

## Intent and scope

One modal can be presented, dismissed and reversed at discrete progress samples.
Model actions are sequential. There is no external data, real clock, gesture
recognizer or concurrent effect. The example viewport is 320 × 640 logical points;
the panel is 280 × 240 at x=20, with y moving from 400 to 200.

States: hidden, opening, openingHalf, visible, closing, closingHalf, plus invalid
(a negative-fixture state that must not be reachable). Actions: present, dismiss,
tick. Initial state: hidden. Unlisted pairs stutter.

| From | Action | To |
| --- | --- | --- |
| hidden | present | opening |
| opening | tick | openingHalf |
| openingHalf | tick | visible |
| visible | dismiss | closing |
| closing | tick | closingHalf |
| closingHalf | tick | hidden |
| opening | dismiss | hidden |
| openingHalf | dismiss | closingHalf |
| closing | present | visible |
| closingHalf | present | openingHalf |

Progress: hidden/opening=0; openingHalf/closingHalf=0.5; visible/closing=1.
Invalid has no progress or panel. Route is modal except in hidden/invalid.
Panel interaction is enabled only in visible. Debug controls outside the panel
remain enabled so the demo can send reversal actions intentionally.

## Law ledger

| ID | Requirement | Model scope |
| --- | --- | --- |
| modal.valid-state | invalid is unreachable | State |
| modal.route | hidden has no destination; active states have exactly one | State |
| modal.interaction | Only visible enables panel interaction | State |
| modal.containment | Panel rectangle stays in declared viewport at valid samples | State |
| modal.reversal | Reversing direction preserves current sampled progress | Edge |
| modal.completion | Two ticks finish uninterrupted opening/closing | Fixed-action path |

`vung check modal --all` evaluates the six executable laws against the same
transition table and projection expressions used by the demo. A closed reachable
graph yields EXHAUSTIVE per law. State and edge bounds can leave cases unchecked.
The completion law quantifies over a two-tick continuation from reachable
opening and closing states.

## Positive and negative witnesses

Positive: hidden → present → opening → tick → openingHalf → dismiss → closingHalf
→ present → openingHalf → tick → visible → dismiss → closing → tick → closingHalf
→ tick → hidden. Repeated present/dismiss actions follow the stutter policy.

Negative fixture: replace openingHalf/dismiss target with invalid. The explorer
must report REFUTED and return `present, tick, dismiss`; runtime replay must end
at invalid. This fixture lives in tests and is never selected by the demo.

The mutation tests also give hidden a route, enable interaction during closing,
move the panel outside the viewport, jump progress on reversal, and stall an
opening tick. Each mutation refutes its intended law and replays through the
runtime.

## End-to-end acceptance

The model drives the runtime and SwiftUI demo. The explorer reports each law and
can emit hashed replay artifacts for refutations. The native test harness
records TESTED evidence for actual macOS observations. The scope is a fixed
model viewport and sampled motion. Continuous timing, unconditional liveness,
and general app correctness remain outside the modal contract.
