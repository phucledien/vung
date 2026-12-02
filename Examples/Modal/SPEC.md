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

| ID | Requirement | Current evidence | Next gate |
| --- | --- | --- | --- |
| modal.valid-state | invalid is unreachable | EXHAUSTIVE finite explorer | Preserve status and add artifact hashes |
| modal.route | hidden has no destination; active states have exactly one | TESTED projection cases | Projection IR and independent law |
| modal.interaction | Only visible enables panel interaction | TESTED Boolean projection | Native hit-test and accessibility tests |
| modal.containment | Panel rectangle stays in declared viewport at valid samples | TESTED finite projections | Geometry expression IR and scoped numeric obligations |
| modal.reversal | Reversing direction preserves current sampled progress | TESTED all four reversal edges | Edge-law IR and later continuous refinement |
| modal.completion | Two ticks finish uninterrupted opening/closing | TESTED expected runtime trace | Explicit bounded response law; no unconditional liveness |

Only `modal.valid-state` is a machine-readable invariant consumed by the current
explorer. Other IDs are specification records for upcoming obligations; do not
claim they have EXHAUSTIVE or PROVED status from `vung check modal`.

## Positive and negative witnesses

Positive: hidden → present → opening → tick → openingHalf → dismiss → closingHalf
→ present → openingHalf → tick → visible → dismiss → closing → tick → closingHalf
→ tick → hidden. Repeated present/dismiss actions follow the stutter policy.

Negative fixture: replace openingHalf/dismiss target with invalid. The explorer
must report REFUTED and return `present, tick, dismiss`; runtime replay must end
at invalid. This fixture lives in tests and is never selected by the demo.

Later mutations: enable interaction during closing; give a hidden state a route;
move panel outside viewport; jump progress on reversal. Each must fail its own
law/check, not merely modal.valid-state.

## End-to-end acceptance

Stage 0 connects model → runtime → SwiftUI store/demo, and model + law → explorer
→ diagnostic report, with counterexample replay tests. Stage 1 closes the missing
projection IR and native observation gaps. No continuous animation, universal UI
fidelity, liveness without ticks or general app correctness is claimed today.
