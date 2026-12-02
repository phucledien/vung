import VungCore

public struct FiniteLaw<
    State: Hashable & Codable & Sendable,
    Action: Hashable & Codable & Sendable,
    ScalarField: Hashable & Codable & Sendable,
    BooleanField: Hashable & Codable & Sendable
>: Codable, Sendable {
    public typealias Projections = FiniteProjections<State, ScalarField, BooleanField>

    public enum Moment: String, Codable, Sendable {
        case source, target
    }

    public enum Inputs: ExpressionInputs {
        public enum Scalar: Codable, Sendable {
            case field(Moment, ScalarField)
        }

        public enum Boolean: Codable, Sendable {
            case stateIs(Moment, State)
            case actionIs(Action)
            case field(Moment, BooleanField)
        }
    }

    public typealias Predicate = Expressions<Inputs>.Boolean

    public enum Scope: String, Codable, Sendable {
        case state, edge, path
    }

    public let id: String
    public let requirement: String
    public let scope: Scope
    public let predicate: Predicate
    public let continuation: [Action]

    public init(id: String, requirement: String, scope: Scope, continuation: [Action] = [], predicate: Predicate) {
        self.id = id
        self.requirement = requirement
        self.scope = scope
        self.continuation = continuation
        self.predicate = predicate
    }

    public func validate(
        model: FiniteModel<State, Action>, projections: Projections
    ) throws {
        let states = Set(model.states)
        let actions = Set(model.actions)
        guard (scope == .path) == !continuation.isEmpty,
              continuation.allSatisfy(actions.contains) else { throw ModelError.unknownAction }
        let scalars = Set(projections.scalars.map(\.field))
        let booleans = Set(projections.booleans.map(\.field))

        func check(_ moment: Moment) throws {
            guard moment == .source || scope != .state else { throw ExpressionError.missingProjection }
        }

        try predicate.validate(scalar: { input in
            switch input {
            case .field(let moment, let field):
                try check(moment)
                guard scalars.contains(field) else { throw ExpressionError.missingProjection }
            }
        }, boolean: { input in
            switch input {
            case .stateIs(let moment, let state):
                try check(moment)
                guard states.contains(state) else { throw ModelError.unknownState }
            case .actionIs(let action):
                guard scope == .edge, actions.contains(action) else { throw ModelError.unknownAction }
            case .field(let moment, let field):
                try check(moment)
                guard booleans.contains(field) else { throw ExpressionError.missingProjection }
            }
        })
    }

    public func holds(
        from source: State, observed sourceFields: Projections.Observation,
        action: Action? = nil, to target: State? = nil, observed targetFields: Projections.Observation? = nil
    ) throws -> Bool {
        func observation(_ moment: Moment) throws -> Projections.Observation {
            switch moment {
            case .source: return sourceFields
            case .target:
                guard scope != .state, let targetFields else { throw ExpressionError.missingProjection }
                return targetFields
            }
        }

        return try predicate.holds(scalar: { input in
            switch input {
            case .field(let moment, let field): return try observation(moment).scalar(field)
            }
        }, boolean: { input in
            switch input {
            case .stateIs(.source, let state): return source == state
            case .stateIs(.target, let state):
                guard scope != .state, let target else { throw ExpressionError.missingProjection }
                return target == state
            case .actionIs(let expected):
                guard scope == .edge, let action else { throw ExpressionError.missingProjection }
                return action == expected
            case .field(let moment, let field): return try observation(moment).boolean(field)
            }
        })
    }
}
