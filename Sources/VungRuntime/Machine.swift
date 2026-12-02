import VungCore

/// Executes the exact table consumed by the explorer. Not a verified interpreter.
public struct Machine<State: Hashable & Sendable, Action: Hashable & Sendable>: Sendable {
    public let model: FiniteModel<State, Action>
    public private(set) var state: State

    public init(model: FiniteModel<State, Action>) {
        self.model = model
        self.state = model.initial
    }

    @discardableResult
    public mutating func send(_ action: Action) throws -> State {
        state = try model.step(from: state, action: action)
        return state
    }
}
