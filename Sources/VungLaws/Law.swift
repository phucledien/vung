import VungIR

/// A requirement stated over model fields, written and reviewed apart from the transitions.
public struct Law: Codable, Hashable, Sendable {
    public enum Scope: String, Codable, Sendable {
        /// `predicate` holds in every reachable state.
        case invariant
        /// `predicate` holds for every accepted transition. `state` reads the state before
        /// the event, `next` the state after it, and `param` the payload when `event` is set.
        case prePost
        /// Every reachable state satisfying `predicate` has some path to a state satisfying `target`.
        /// This is existential recovery, not a promise that progress will happen.
        case canReach
    }

    public let id: String
    public let requirement: String
    public let scope: Scope
    public let event: String?
    public let predicate: Expr
    public let target: Expr?
    public let assumptions: [String]

    public static func invariant(_ id: String, _ requirement: String, _ predicate: Expr,
                                 assumptions: [String] = []) -> Law {
        Law(id: id, requirement: requirement, scope: .invariant, event: nil, predicate: predicate,
            target: nil, assumptions: assumptions)
    }

    public static func prePost(_ id: String, _ requirement: String, on event: String? = nil, _ predicate: Expr,
                               assumptions: [String] = []) -> Law {
        Law(id: id, requirement: requirement, scope: .prePost, event: event, predicate: predicate,
            target: nil, assumptions: assumptions)
    }

    public static func canReach(_ id: String, _ requirement: String, from source: Expr, to target: Expr,
                                assumptions: [String] = []) -> Law {
        Law(id: id, requirement: requirement, scope: .canReach, event: nil, predicate: source,
            target: target, assumptions: assumptions)
    }

    public func validate(against model: Model) throws {
        switch scope {
        case .invariant:
            guard event == nil, target == nil else { throw ModelIssue.illTyped(id) }
            try model.requireBoolean(predicate, context: id)
        case .prePost:
            guard target == nil else { throw ModelIssue.illTyped(id) }
            var parameters: [ParameterDecl] = []
            if let event {
                guard let declaration = model.event(event) else { throw ModelIssue.unknownReference(event) }
                parameters = declaration.parameters
            }
            try model.requireBoolean(predicate, parameters: parameters, allowNext: true, context: id)
        case .canReach:
            guard event == nil, let target else { throw ModelIssue.illTyped(id) }
            try model.requireBoolean(predicate, context: id)
            try model.requireBoolean(target, context: id)
        }
    }
}
