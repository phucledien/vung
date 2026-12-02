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
    public let counterexample: [Action]?
    public let violatingState: State?
}

public enum Explorer {
    public static func check<S, A>(
        _ model: FiniteModel<S, A>, law: Invariant<S>, maxDepth: Int = 16, maxStates: Int = 10_000
    ) throws -> Exploration<S, A> {
        try search(model, lawID: law.id, semantics: VungSemantics.version, maxDepth: maxDepth, maxStates: maxStates,
                   stateHolds: law.predicate.holds(in:))
    }

    public static func check<S, A, F, B>(
        _ model: FiniteModel<S, A>, projections: FiniteProjections<S, F, B>, law: FiniteLaw<S, A, F, B>,
        maxDepth: Int = 16, maxStates: Int = 10_000
    ) throws -> Exploration<S, A> {
        try projections.validate(states: model.states)
        try law.validate(model: model, projections: projections)
        switch law.scope {
        case .state:
            return try search(model, lawID: law.id, semantics: VungSemantics.projectionVersion,
                              maxDepth: maxDepth, maxStates: maxStates, stateHolds: { state in
                try law.holds(from: state, observed: projections.observe(state))
            })
        case .edge:
            return try search(model, lawID: law.id, semantics: VungSemantics.projectionVersion,
                              maxDepth: maxDepth, maxStates: maxStates, edgeHolds: { source, action, target in
                try law.holds(from: source, observed: projections.observe(source), action: action,
                              to: target, observed: projections.observe(target))
            })
        case .path:
            return try search(model, lawID: law.id, semantics: VungSemantics.projectionVersion,
                              maxDepth: maxDepth, maxStates: maxStates,
                              continuation: law.continuation, pathHolds: { source, target in
                try law.holds(from: source, observed: projections.observe(source),
                              to: target, observed: projections.observe(target))
            })
        }
    }

    private static func search<S, A>(
        _ model: FiniteModel<S, A>, lawID: String, semantics: String, maxDepth: Int, maxStates: Int,
        stateHolds: (S) throws -> Bool = { _ in true },
        edgeHolds: ((S, A, S) throws -> Bool)? = nil,
        continuation: [A] = [], pathHolds: ((S, S) throws -> Bool)? = nil
    ) throws -> Exploration<S, A> {
        var queue: [(state: S, depth: Int, parent: Int?, action: A?)] = [(model.initial, 0, nil, nil)]
        var seen: Set<S> = [model.initial]
        var cursor = 0
        var checkedTransitions = 0
        var depthTruncated = false
        var statesTruncated = false

        func trace(to index: Int) -> [A] {
            var index = index
            var actions: [A] = []
            while let parent = queue[index].parent, let action = queue[index].action {
                actions.append(action)
                index = parent
            }
            return Array(actions.reversed())
        }

        func result(_ status: GuaranteeStatus, _ reason: String,
                    trace: [A]? = nil, state: S? = nil) -> Exploration<S, A> {
            Exploration(status: status, lawID: lawID, semantics: semantics,
                        visitedStates: cursor, checkedTransitions: checkedTransitions,
                        maxDepth: maxDepth, maxStates: maxStates, reason: reason,
                        counterexample: trace, violatingState: state)
        }

        guard maxDepth >= 0, maxStates > 0 else {
            return result(.error, "Depth must be nonnegative and state budget positive.")
        }
        while cursor < queue.count {
            let index = cursor
            let item = queue[index]
            cursor += 1
            guard try stateHolds(item.state) else {
                return result(.refuted, "Reachable state violates the law.", trace: trace(to: index), state: item.state)
            }
            if let pathHolds {
                if continuation.count <= maxDepth - item.depth {
                    let end = try continuation.reduce(item.state) { try model.step(from: $0, action: $1) }
                    guard try pathHolds(item.state, end) else {
                        return result(.refuted, "Reachable state violates the fixed-action path law.",
                                      trace: trace(to: index) + continuation, state: end)
                    }
                } else {
                    depthTruncated = true
                }
            }
            for action in model.actions {
                if edgeHolds != nil && item.depth == maxDepth {
                    depthTruncated = true
                    break
                }
                let next = try model.step(from: item.state, action: action)
                checkedTransitions += 1
                if let edgeHolds, try !edgeHolds(item.state, action, next) {
                    return result(.refuted, "Reachable edge violates the law.",
                                  trace: trace(to: index) + [action], state: next)
                }
                if seen.contains(next) { continue }
                guard item.depth < maxDepth else { depthTruncated = true; continue }
                guard seen.count < maxStates else { statesTruncated = true; continue }
                seen.insert(next)
                queue.append((next, item.depth + 1, index, action))
            }
        }
        if statesTruncated {
            return result(.unknown, "State budget exhausted; frontier remains unchecked.")
        }
        if depthTruncated {
            return result(.bounded, "The depth limit leaves states or edges unchecked.")
        }
        return result(.exhaustive, "The reachable graph closed under every declared action and the law held.")
    }
}
