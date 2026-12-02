# Workbench examples

The iOS and macOS targets share SwiftUI views, actions and a local Swift package.
The examples deliberately use local data and simulated service replies.

| Example | Requirement | Evidence |
| --- | --- | --- |
| Checkout | Cart holds zero to three items. Delivery and payment require an item. A pending route has one active request. A successful order has exactly one receipt. Replies for cancelled or completed requests leave state unchanged. | Five finite model laws, runtime tests and native checkout replay |
| Motion | Retargeting begins from the current progress. Reduced Motion settles immediately. Equal-size contained endpoint rectangles produce a contained exact interpolated sample. | Swift sample tests, exact arithmetic proofs and native interaction tests |
| Components | The same button style is used across examples. Primary text meets a 4.5:1 contrast target. Enabled buttons offer at least a 44 pt interaction target. Disabled save controls cannot be activated. | sRGB token tests and native accessibility frame and enabled-state checks |

## Checkout event witness

1. Open the cart while empty and observe that delivery is disabled.
2. Add an item, choose delivery, review the total and submit attempt 1.
3. Cancel attempt 1 and submit attempt 2. Return a late success for attempt 1.
4. The app remains pending for attempt 2. Return success for attempt 2 and observe
   one receipt. A duplicate or failed reply after completion leaves the order unchanged.

The model caps an order at two attempts. A fresh order starts a fresh runtime.
The view sends explicit response events so all paths can be demonstrated without
network or credentials.

## Pending payment recovery

Handover requirement C6 asks whether every reachable pending payment has some
finite sequence of modeled events leading to retry or completion. The separate
`vung recover checkout` check evaluates this proposed release obligation under
the same two-attempt domain as the five checkout laws. Adoption as a required
gate awaits owner review.

A current-token timeout lets the first attempt retry. A matching success can
complete the second attempt. If all actions from a reachable pending state
stutter, the checker returns a shortest path from the initial state to that
trapped payment. It requires at least one reachable pending state and a closed
graph for `EXHAUSTIVE`. A state budget that prevents closure yields `UNKNOWN`.
Guarantees of eventual delivery on every schedule or completion by a deadline
would require additional service and fairness assumptions.

## Visual and motion scope

The component gallery uses native accessibility semantics and system text sizes.
The motion example's interactive timeline uses Swift Double and system uptime.
The exact layout inspector uses a checked rational sample and a fixed viewport
in logical points. The theorem's geometry assumptions belong to the inspector.
