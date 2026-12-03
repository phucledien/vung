import VungIR
import VungLaws
import VungRuntime
import VungVerification

/// A self-contained counterexample for a guarded model: the model, the law, and the events.
public struct ModelWitness: Codable, Sendable {
    public let schemaVersion: Int
    public let semantics: String
    public let model: ModelSpec
    public let law: Law
    public let identity: EvidenceIdentity
    public let events: [Event]
    public let violatingState: ModelState

    public init(model: Model, law: Law, result: ModelExploration) throws {
        guard result.status == .refuted, result.lawID == law.id,
              let events = result.counterexample, let state = result.violatingState else {
            throw ArtifactError.invalidCounterexample
        }
        schemaVersion = 1
        semantics = model.spec.semantics
        self.model = model.spec
        self.law = law
        identity = try EvidenceIdentity(model: model.spec, law: law, assumptions: law.assumptions)
        self.events = events
        violatingState = state
        _ = try replay()
    }

    /// Re-executes the events through the production runtime and confirms the violation happens again.
    @discardableResult
    public func replay() throws -> ModelState {
        guard schemaVersion == 1, semantics == VungIRSemantics.version else { throw ArtifactError.unsupportedSchema }
        guard try EvidenceIdentity(model: model, law: law, assumptions: law.assumptions) == identity else {
            throw ArtifactError.identityMismatch
        }
        let validated = try Model(model)
        try law.validate(against: validated)
        var runtime = ModelRuntime(model: validated)
        var before = runtime.state
        var last: (event: Event, outcome: Outcome)?
        for (offset, event) in events.enumerated() {
            before = runtime.state
            let outcome = runtime.dispatch(event)
            last = (event, outcome)
            if case .accepted = outcome { continue }
            // Only the final event may fail to commit, and only by trapping.
            guard offset == events.count - 1, case .trap = outcome, before == violatingState else {
                throw ArtifactError.invalidCounterexample
            }
            return before
        }
        guard runtime.state == violatingState else { throw ArtifactError.invalidCounterexample }

        let violated: Bool
        switch law.scope {
        case .invariant:
            violated = try law.predicate.evaluate(state: runtime.state) == .bool(false)
        case .prePost:
            guard let last, law.event == nil || law.event == last.event.id else {
                throw ArtifactError.invalidCounterexample
            }
            violated = try law.predicate.evaluate(state: before, parameters: law.event == nil ? [:] : last.event.arguments,
                                                  next: runtime.state) == .bool(false)
        case .canReach:
            guard let target = law.target, try law.predicate.evaluate(state: runtime.state) == .bool(true),
                  let onward = try ModelExplorer.reachableStates(validated, from: runtime.state) else {
                throw ArtifactError.invalidCounterexample
            }
            violated = try !onward.contains { try target.evaluate(state: $0) == .bool(true) }
        }
        guard violated else { throw ArtifactError.invalidCounterexample }
        return runtime.state
    }
}
