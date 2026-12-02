import VungCore
import VungLogic
import VungVerification

extension Explorer {
    public static func certificate<S, A, F, B>(
        _ model: FiniteModel<S, A>, projections: FiniteProjections<S, F, B>, law: FiniteLaw<S, A, F, B>
    ) throws -> FiniteCertificate {
        try projections.validate(states: model.states)
        try law.validate(model: model, projections: projections)
        let index = Dictionary(uniqueKeysWithValues: model.states.enumerated().map { ($0.element, $0.offset) })
        var reachable: [S] = [model.initial]
        var seen: Set<S> = [model.initial]
        var cursor = 0
        while cursor < reachable.count {
            let state = reachable[cursor]
            cursor += 1
            for action in model.actions {
                let target = try model.step(from: state, action: action)
                if seen.insert(target).inserted { reachable.append(target) }
            }
        }

        let values = try Dictionary(uniqueKeysWithValues: model.states.map { ($0, try projections.observe($0)) })
        let cases = try model.states.flatMap { state in
            try model.actions.enumerated().map { actionIndex, action -> FiniteCertificate.Case in
                let target = try model.step(from: state, action: action)
                let lawHolds: Bool
                switch law.scope {
                case .state:
                    lawHolds = try law.holds(from: state, observed: values[state]!)
                case .edge:
                    lawHolds = try law.holds(from: state, observed: values[state]!, action: action,
                                             to: target, observed: values[target]!)
                case .path:
                    let end = try law.continuation.reduce(state) { try model.step(from: $0, action: $1) }
                    lawHolds = try law.holds(from: state, observed: values[state]!, to: end, observed: values[end]!)
                }
                return FiniteCertificate.Case(state: index[state]!, action: actionIndex,
                                              target: index[target]!, lawHolds: lawHolds)
            }
        }
        return FiniteCertificate(initial: index[model.initial]!, closure: reachable.map { index[$0]! }.sorted(), cases: cases)
    }
}
