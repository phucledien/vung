/// Versioned semantics for the initial, deliberately finite IR fragment.
public enum VungSemantics {
    public static let version = "finite-table-v0"
    public static let projectionVersion = "finite-projections-v1"
}

public enum ModelError: Error, Equatable {
    case emptyDomain, duplicateState, duplicateAction, invalidInitialState
    case invalidTransition, nondeterministicTransition, unknownState, unknownAction
}

public struct Transition<State: Hashable & Sendable, Action: Hashable & Sendable>: Sendable {
    public let from: State
    public let action: Action
    public let to: State

    public init(_ from: State, _ action: Action, _ to: State) {
        self.from = from
        self.action = action
        self.to = to
    }
}

/// A closed, typed transition table. Unlisted state/action pairs stutter.
/// No arbitrary closures or Swift source translation are part of this IR.
public struct FiniteModel<State: Hashable & Sendable, Action: Hashable & Sendable>: Sendable {
    public let states: [State]
    public let actions: [Action]
    public let initial: State
    public let transitions: [Transition<State, Action>]
    private let stateDomain: Set<State>
    private let actionDomain: Set<Action>
    private let table: [State: [Action: State]]

    public init(states: [State], actions: [Action], initial: State,
                transitions: [Transition<State, Action>]) throws {
        guard !states.isEmpty, !actions.isEmpty else { throw ModelError.emptyDomain }
        let stateDomain = Set(states)
        let actionDomain = Set(actions)
        guard stateDomain.count == states.count else { throw ModelError.duplicateState }
        guard actionDomain.count == actions.count else { throw ModelError.duplicateAction }
        guard stateDomain.contains(initial) else { throw ModelError.invalidInitialState }
        var table: [State: [Action: State]] = [:]
        for edge in transitions {
            guard stateDomain.contains(edge.from), stateDomain.contains(edge.to),
                  actionDomain.contains(edge.action) else { throw ModelError.invalidTransition }
            guard table[edge.from]?[edge.action] == nil else {
                throw ModelError.nondeterministicTransition
            }
            table[edge.from, default: [:]][edge.action] = edge.to
        }
        self.states = states
        self.actions = actions
        self.initial = initial
        self.transitions = transitions
        self.stateDomain = stateDomain
        self.actionDomain = actionDomain
        self.table = table
    }

    public func step(from state: State, action: Action) throws -> State {
        guard stateDomain.contains(state) else { throw ModelError.unknownState }
        guard actionDomain.contains(action) else { throw ModelError.unknownAction }
        return table[state]?[action] ?? state
    }
}
