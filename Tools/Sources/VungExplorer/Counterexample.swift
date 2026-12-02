import VungCore
import VungLogic
import VungRuntime

public struct EvidenceIdentity: Codable, Equatable, Sendable {
    public let modelHash: String
    public let lawHash: String
    public let assumptionHash: String

    public init(model: some Encodable, law: some Encodable, assumptions: [String]) throws {
        modelHash = try CanonicalIR.hash(model)
        lawHash = try CanonicalIR.hash(law)
        assumptionHash = try CanonicalIR.hash(assumptions)
    }
}

public struct Counterexample<
    State: Hashable & Codable & Sendable,
    Action: Hashable & Codable & Sendable,
    ScalarField: Hashable & Codable & Sendable,
    BooleanField: Hashable & Codable & Sendable
>: Codable, Sendable {
    public typealias Model = ProjectedModel<State, Action, ScalarField, BooleanField>
    public typealias Law = FiniteLaw<State, Action, ScalarField, BooleanField>

    public let schemaVersion: Int
    public let model: Model
    public let law: Law
    public let assumptions: [String]
    public let identity: EvidenceIdentity
    public let actions: [Action]
    public let violatingState: State

    public init(model: Model, law: Law, assumptions: [String], result: Exploration<State, Action>) throws {
        guard result.status == .refuted, result.lawID == law.id, result.semantics == model.semantics,
              let actions = result.counterexample, let state = result.violatingState else {
            throw ArtifactError.invalidCounterexample
        }
        self.schemaVersion = 1
        self.model = model
        self.law = law
        self.assumptions = assumptions
        self.identity = try EvidenceIdentity(model: model, law: law, assumptions: assumptions)
        self.actions = actions
        self.violatingState = state
        _ = try replay()
    }

    public func replay() throws -> State {
        guard schemaVersion == 1 else { throw ArtifactError.unsupportedSchema }
        guard try EvidenceIdentity(model: model, law: law, assumptions: assumptions) == identity else {
            throw ArtifactError.identityMismatch
        }
        return try Self.replay(model: model, law: law, actions: actions, violatingState: violatingState)
    }

    /// Re-execute each event and evaluate the independent law on its declared scope.
    public static func replay(model: Model, law: Law, actions: [Action], violatingState: State,
                              onStep: (State, Action, State) -> Void = { _, _, _ in }) throws -> State {
        let table = try model.validated()
        try law.validate(model: table, projections: model.projections)
        var machine = Machine(model: table)
        let suffixLength: Int
        switch law.scope {
        case .state: suffixLength = 0
        case .edge: suffixLength = 1
        case .path:
            suffixLength = law.continuation.count
            guard actions.suffix(suffixLength).elementsEqual(law.continuation) else {
                throw ArtifactError.invalidCounterexample
            }
        }
        guard actions.count >= suffixLength else { throw ArtifactError.invalidCounterexample }
        var source = machine.state
        for (index, action) in actions.enumerated() {
            let before = machine.state
            if index == actions.count - suffixLength { source = before }
            let after = try machine.send(action)
            onStep(before, action, after)
        }
        guard machine.state == violatingState else { throw ArtifactError.invalidCounterexample }

        let holds: Bool
        switch law.scope {
        case .state:
            holds = try law.holds(from: machine.state, observed: model.projections.observe(machine.state))
        case .edge, .path:
            holds = try law.holds(from: source, observed: model.projections.observe(source), action: actions.last,
                                 to: machine.state, observed: model.projections.observe(machine.state))
        }
        guard !holds else { throw ArtifactError.invalidCounterexample }
        return machine.state
    }
}
