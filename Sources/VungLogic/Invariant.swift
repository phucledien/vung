/// Inspectable finite-state law expressions, independent of transition code.
public indirect enum StatePredicate<State: Hashable & Sendable>: Sendable {
    case oneOf(Set<State>)
    case not(StatePredicate<State>)
    case all([StatePredicate<State>])
    case any([StatePredicate<State>])

    public func holds(in state: State) -> Bool {
        switch self {
        case .oneOf(let states): states.contains(state)
        case .not(let predicate): !predicate.holds(in: state)
        case .all(let predicates): predicates.allSatisfy { $0.holds(in: state) }
        case .any(let predicates): predicates.contains { $0.holds(in: state) }
        }
    }
}

public struct Invariant<State: Hashable & Sendable>: Sendable {
    public let id: String
    public let requirement: String
    public let predicate: StatePredicate<State>

    public init(id: String, requirement: String, predicate: StatePredicate<State>) {
        self.id = id
        self.requirement = requirement
        self.predicate = predicate
    }
}
