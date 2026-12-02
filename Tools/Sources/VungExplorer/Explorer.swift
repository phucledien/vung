import VungCore
import VungLogic
import VungVerification

public struct Exploration<State: Hashable & Sendable, Action: Hashable & Sendable>: Sendable {
    public let status: GuaranteeStatus
    public let lawID: String
    public let semantics: String
    public let visitedStates: Int
    public let checkedTransitions: Int
    public let maxDepth: Int
    public let maxStates: Int
    public let reason: String
    /// Replay from the model's initial state. Empty when initial state violates.
    public let counterexample: [Action]?
    public let violatingState: State?
}

public enum Explorer {
    /// BFS over the complete action alphabet. Only state invariants are supported.
    public static func check<S, A>(
        _ model: FiniteModel<S, A>, law: Invariant<S>, maxDepth: Int = 16, maxStates: Int = 10_000
    ) throws -> Exploration<S, A> {
        var queue: [(state: S, trace: [A])] = [(model.initial, [])]
        var seen: Set<S> = [model.initial]
        var cursor = 0
        var checkedTransitions = 0
        var truncated = false
        func result(_ status: GuaranteeStatus, _ reason: String,
                    trace: [A]? = nil, state: S? = nil) -> Exploration<S, A> {
            Exploration(status: status, lawID: law.id, semantics: VungSemantics.version,
                        visitedStates: cursor, checkedTransitions: checkedTransitions,
                        maxDepth: maxDepth, maxStates: maxStates, reason: reason,
                        counterexample: trace, violatingState: state)
        }
        guard maxDepth >= 0, maxStates > 0 else {
            return result(.error, "Depth must be nonnegative and state budget positive.")
        }
        while cursor < queue.count {
            let item = queue[cursor]
            cursor += 1
            guard law.predicate.holds(in: item.state) else {
                return result(.refuted, "Reachable state violates the law.", trace: item.trace, state: item.state)
            }
            for action in model.actions {
                let next = try model.step(from: item.state, action: action)
                checkedTransitions += 1
                if seen.contains(next) { continue }
                guard item.trace.count < maxDepth else { truncated = true; continue }
                guard seen.count < maxStates else {
                    return result(.unknown, "State budget exhausted; frontier remains unchecked.")
                }
                seen.insert(next)
                queue.append((next, item.trace + [action]))
            }
        }
        return truncated
            ? result(.bounded, "All reachable states through the requested depth checked; deeper states remain.")
            : result(.exhaustive, "Reachable finite graph closed under every declared action; state invariant holds.")
    }
}
