#if canImport(SwiftUI)
import SwiftUI
import VungCore
import VungRuntime

/// UI state is a projection of the runtime; the adapter has no second reducer.
@MainActor
public final class ModelStore<State: Hashable & Sendable, Action: Hashable & Sendable>: ObservableObject {
    @Published public private(set) var state: State
    private var machine: Machine<State, Action>

    public init(model: FiniteModel<State, Action>) {
        machine = Machine(model: model)
        state = model.initial
    }

    public func send(_ action: Action) throws {
        state = try machine.send(action)
    }
}
#endif
