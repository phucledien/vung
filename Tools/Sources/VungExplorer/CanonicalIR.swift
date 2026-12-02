import Foundation
import VungCore

public enum ArtifactError: Error, Equatable {
    case noncanonical, unsupportedSchema, identityMismatch, invalidCounterexample
}

public enum CanonicalIR {
    public static func encode(_ value: some Encodable) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(value)
    }

    public static func decode<Value: Codable>(_ type: Value.Type, from data: Data) throws -> Value {
        let content = data.last == 10 ? Data(data.dropLast()) : data
        let value = try JSONDecoder().decode(type, from: content)
        guard try encode(value) == content else { throw ArtifactError.noncanonical }
        return value
    }

    public static func hash(_ value: some Encodable) throws -> String {
        try hashBytes(encode(value))
    }

    public static func hashBytes(_ data: Data) -> String { SHA256.hexDigest(data) }
}

public struct ProjectedModel<
    State: Hashable & Codable & Sendable,
    Action: Hashable & Codable & Sendable,
    ScalarField: Hashable & Codable & Sendable,
    BooleanField: Hashable & Codable & Sendable
>: Codable, Sendable {
    public typealias Projections = FiniteProjections<State, ScalarField, BooleanField>

    private struct Entry: Codable, Sendable {
        let source: State
        let action: Action
        let target: State
    }

    public static var currentSchema: Int { 1 }
    public let schemaVersion: Int
    public let semantics: String
    public let projections: Projections
    public let states: [State]
    public let actions: [Action]
    public let initial: State
    private let transitions: [Entry]

    public init(_ model: FiniteModel<State, Action>, projections: Projections) {
        schemaVersion = Self.currentSchema
        semantics = VungSemantics.projectionVersion
        self.projections = projections
        states = model.states
        actions = model.actions
        initial = model.initial
        let stateOrder = Dictionary(uniqueKeysWithValues: states.enumerated().map { ($0.element, $0.offset) })
        let actionOrder = Dictionary(uniqueKeysWithValues: actions.enumerated().map { ($0.element, $0.offset) })
        transitions = model.transitions.map { Entry(source: $0.from, action: $0.action, target: $0.to) }
            .sorted {
                (stateOrder[$0.source]!, actionOrder[$0.action]!) < (stateOrder[$1.source]!, actionOrder[$1.action]!)
            }
    }

    public func validated() throws -> FiniteModel<State, Action> {
        guard schemaVersion == Self.currentSchema, semantics == VungSemantics.projectionVersion else {
            throw ArtifactError.unsupportedSchema
        }
        let model = try FiniteModel(states: states, actions: actions, initial: initial,
                                    transitions: transitions.map { .init($0.source, $0.action, $0.target) })
        guard try CanonicalIR.encode(Self(model, projections: projections)) == CanonicalIR.encode(self) else {
            throw ArtifactError.noncanonical
        }
        try projections.validate(states: states)
        return model
    }
}
