import VungCore
import VungLogic
import VungVerification

public struct RecoveryResult<State: Hashable & Sendable, Action: Hashable & Sendable>: Sendable {
    public let status: GuaranteeStatus
    public let reason: String
    public let graphClosed: Bool
    public let visitedStates: Int
    public let checkedTransitions: Int
    public let reachableSources: Int?
    public let counterexample: [Action]?
    public let violatingState: State?
}

extension Explorer {
    /// Checks existential recovery on the closed reachable graph. The counterexample
    /// leads from the initial state to a source with no path to any destination.
    public static func checkRecovery<S, A>(
        _ model: FiniteModel<S, A>, law: FiniteRecoveryLaw<S>, maxStates: Int = 10_000
    ) throws -> RecoveryResult<S, A> {
        let domain = Set(model.states)
        let sources = Set(law.sources)
        let destinations = Set(law.destinations)
        guard sources.isSubset(of: domain), destinations.isSubset(of: domain) else {
            throw ModelError.unknownState
        }
        var queue = [model.initial]
        var seen: Set<S> = [model.initial]
        var parent: [S: (state: S, action: A)] = [:]
        var predecessors: [S: Set<S>] = [:]
        var cursor = 0
        var edges = 0

        func result(_ status: GuaranteeStatus, _ reason: String, closed: Bool = false,
                    sourceCount: Int? = nil, trace: [A]? = nil, trapped: S? = nil) -> RecoveryResult<S, A> {
            RecoveryResult(status: status, reason: reason, graphClosed: closed, visitedStates: cursor,
                           checkedTransitions: edges, reachableSources: sourceCount,
                           counterexample: trace, violatingState: trapped)
        }

        guard maxStates > 0 else { return result(.error, "State budget must be positive.") }
        while cursor < queue.count {
            let state = queue[cursor]
            cursor += 1
            for action in model.actions {
                let next = try model.step(from: state, action: action)
                edges += 1
                if next == state { continue }
                if !seen.contains(next) {
                    guard queue.count < maxStates else {
                        return result(.unknown, "State budget exhausted before the reachable graph closed.")
                    }
                    seen.insert(next)
                    queue.append(next)
                    parent[next] = (state, action)
                }
                predecessors[next, default: []].insert(state)
            }
        }

        let reachableSources = queue.filter(sources.contains)
        guard !reachableSources.isEmpty else {
            return result(.unknown, "No source of the recovery law is reachable.", closed: true, sourceCount: 0)
        }

        // Reverse search marks precisely the states with at least one path to a destination.
        var frontier = queue.filter(destinations.contains)
        var canRecover = Set(frontier)
        while let state = frontier.popLast() {
            for prior in predecessors[state] ?? [] where canRecover.insert(prior).inserted {
                frontier.append(prior)
            }
        }
        if let trapped = reachableSources.first(where: { !canRecover.contains($0) }) {
            var state = trapped
            var trace: [A] = []
            while let step = parent[state] {
                trace.append(step.action)
                state = step.state
            }
            return result(.refuted, "A reachable source has no path to a destination.", closed: true,
                          sourceCount: reachableSources.count, trace: trace.reversed(), trapped: trapped)
        }
        return result(.exhaustive, "Every reachable source has a finite path to a destination.", closed: true,
                      sourceCount: reachableSources.count)
    }
}
