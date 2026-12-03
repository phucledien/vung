import VungIR

/// Owns the state of a guarded model. `dispatch` is synchronous: it commits an accepted
/// step and hands back the requested effects for an adapter to run afterwards.
public struct ModelRuntime: Sendable {
    public let model: Model
    public private(set) var state: ModelState

    public init(model: Model) {
        self.model = model
        state = model.initial
    }

    @discardableResult
    public mutating func dispatch(_ event: Event) -> Outcome {
        let outcome = model.dispatch(event, in: state)
        if case .accepted(let step) = outcome { state = step.state }
        return outcome
    }
}
