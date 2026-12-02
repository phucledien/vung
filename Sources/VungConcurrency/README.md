# VungConcurrency

A reply for a cancelled request must leave the current attempt untouched. Add the `VungConcurrency` product. Keep one `RequestSlot` with the owning state and capture the ID returned by `begin()` with each request.

```swift
import VungConcurrency

var slot = RequestSlot()
let first = try slot.begin()
slot.cancel()
let retry = try slot.begin()
do {
    try slot.finish(first)
    preconditionFailure("A stale completion was accepted")
} catch RequestSlot.Error.stale {
    precondition(slot.active == retry)
}
try slot.finish(retry)
precondition(slot.active == nil)
```

`begin()` throws `.alreadyActive` if occupied and `.exhausted` if incrementing the generation would overflow. Cancellation clears the active ID and preserves the generation. Commit a response only after checking its ID. Keep generations scoped to their owning slot across retries. Network delivery, cancellation and serializing access are responsibilities of the caller. [Checkout retry example](../../Examples/Workbench/Model/README.md)
