import VungIR
import VungLaws
import VungVerification

public struct ModelExploration: Sendable {
    public let status: GuaranteeStatus
    public let lawID: String
    public let semantics: String
    public let visitedStates: Int
    /// Accepted steps. A blocked event is not an edge.
    public let acceptedTransitions: Int
    public let blockedEvents: Int
    /// How many times the law's premise was exercised. Zero means the result says nothing.
    public let activations: Int
    public let maxDepth: Int
    public let maxStates: Int
    public let reason: String
    public let counterexample: [Event]?
    public let violatingState: ModelState?
}

public enum ModelExplorer {
    /// Breadth-first search over every admissible event from the initial state.
    /// A trap on a reachable state refutes any law: the model is undefined there.
    public static func check(_ model: Model, law: Law, maxDepth: Int = 64,
                             maxStates: Int = 100_000) throws -> ModelExploration {
        try law.validate(against: model)
        let events = try model.admissibleEvents()
        var queue: [(state: ModelState, depth: Int, parent: Int?, event: Event?)] = [(model.initial, 0, nil, nil)]
        var index: [ModelState: Int] = [model.initial: 0]
        var predecessors: [Int: [Int]] = [:]
        var cursor = 0
        var accepted = 0
        var blocked = 0
        var activations = 0
        var depthTruncated = false
        var statesTruncated = false

        func trace(to position: Int) -> [Event] {
            var position = position
            var events: [Event] = []
            while let parent = queue[position].parent, let event = queue[position].event {
                events.append(event)
                position = parent
            }
            return events.reversed()
        }
        func result(_ status: GuaranteeStatus, _ reason: String, trace: [Event]? = nil,
                    state: ModelState? = nil) -> ModelExploration {
            ModelExploration(status: status, lawID: law.id, semantics: model.spec.semantics, visitedStates: cursor,
                             acceptedTransitions: accepted, blockedEvents: blocked, activations: activations,
                             maxDepth: maxDepth, maxStates: maxStates, reason: reason,
                             counterexample: trace, violatingState: state)
        }
        func holds(_ predicate: Expr, _ state: ModelState, _ parameters: [String: Value] = [:],
                   next: ModelState? = nil) throws -> Bool {
            try predicate.evaluate(state: state, parameters: parameters, next: next) == .bool(true)
        }

        guard maxDepth >= 0, maxStates > 0 else {
            return result(.error, "Depth must be nonnegative and state budget positive.")
        }
        do {
            while cursor < queue.count {
                let position = cursor
                let item = queue[position]
                cursor += 1
                if law.scope == .invariant {
                    activations += 1
                    guard try holds(law.predicate, item.state) else {
                        return result(.refuted, "Reachable state violates the invariant.",
                                      trace: trace(to: position), state: item.state)
                    }
                }
                if item.depth == maxDepth {
                    if events.contains(where: { model.dispatch($0, in: item.state) != .blocked }) { depthTruncated = true }
                    continue
                }
                for event in events {
                    switch model.dispatch(event, in: item.state) {
                    case .blocked:
                        blocked += 1
                    case .invalidEvent(let why):
                        return result(.error, "The explorer produced an inadmissible event: \(why).")
                    case .trap(let trap):
                        return result(.refuted, "Definedness: \(trap).", trace: trace(to: position) + [event],
                                      state: item.state)
                    case .accepted(let step):
                        accepted += 1
                        if law.scope == .prePost, law.event == nil || law.event == event.id {
                            activations += 1
                            guard try holds(law.predicate, item.state, law.event == nil ? [:] : event.arguments,
                                            next: step.state) else {
                                return result(.refuted, "Accepted transition \(step.transition) violates the law.",
                                              trace: trace(to: position) + [event], state: step.state)
                            }
                        }
                        let target: Int
                        if let known = index[step.state] {
                            target = known
                        } else {
                            guard queue.count < maxStates else { statesTruncated = true; continue }
                            target = queue.count
                            index[step.state] = target
                            queue.append((step.state, item.depth + 1, position, event))
                        }
                        predecessors[target, default: []].append(position)
                    }
                }
            }
            if statesTruncated { return result(.unknown, "State budget exhausted; frontier remains unchecked.") }
            if depthTruncated { return result(.bounded, "The depth limit leaves states or events unchecked.") }

            if law.scope == .canReach, let goal = law.target {
                let sources = try queue.indices.filter { try holds(law.predicate, queue[$0].state) }
                activations = sources.count
                var frontier = try queue.indices.filter { try holds(goal, queue[$0].state) }
                var canRecover = Set(frontier)
                while let position = frontier.popLast() {
                    for prior in predecessors[position] ?? [] where canRecover.insert(prior).inserted {
                        frontier.append(prior)
                    }
                }
                if let trapped = sources.first(where: { !canRecover.contains($0) }) {
                    return result(.refuted, "A reachable source state has no path to the target.",
                                  trace: trace(to: trapped), state: queue[trapped].state)
                }
            }
            guard activations > 0 else {
                return result(.unknown, "Vacuous: nothing reachable exercises the law.")
            }
            return result(.exhaustive, "The reachable graph closed under every admissible event and the law held.")
        } catch let error as EvaluationError {
            return result(.error, "The law failed to evaluate (\(error)).")
        }
    }

    /// Every reachable state in breadth-first order, or nil when the budget runs out or the model traps.
    public static func reachableStates(_ model: Model, from start: ModelState? = nil,
                                       maxStates: Int = 100_000) throws -> [ModelState]? {
        let events = try model.admissibleEvents()
        let first = start ?? model.initial
        var queue = [first]
        var seen: Set<ModelState> = [first]
        var cursor = 0
        while cursor < queue.count {
            let state = queue[cursor]
            cursor += 1
            for event in events {
                switch model.dispatch(event, in: state) {
                case .blocked: continue
                case .invalidEvent, .trap: return nil
                case .accepted(let step):
                    guard seen.insert(step.state).inserted else { continue }
                    guard queue.count < maxStates else { return nil }
                    queue.append(step.state)
                }
            }
        }
        return queue
    }
}
