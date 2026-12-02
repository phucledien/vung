import Foundation
import XCTest
import VungCore
import VungExplorer
import VungModalExample

final class ModalContractTests: XCTestCase {
    private typealias Model = FiniteModel<ModalState, ModalAction>
    private typealias Artifact = ProjectedModel<ModalState, ModalAction, ModalScalarField, ModalBooleanField>
    private typealias Replay = Counterexample<ModalState, ModalAction, ModalScalarField, ModalBooleanField>

    func testAllLawsCloseTheSameGraph() throws {
        let model = try ModalExample.model()
        for law in ModalLaws.all {
            let result = try Explorer.check(model, projections: ModalExample.projections, law: law)
            XCTAssertEqual(result.status, .exhaustive, law.id)
            XCTAssertEqual(result.visitedStates, 6, law.id)
            XCTAssertEqual(result.checkedTransitions, 18, law.id)
        }
    }

    func testProjectionMutationsAreIndependentlyRefuted() throws {
        let original = ModalExample.projections
        let model = try ModalExample.model()
        let badRoute = try ModalProjections(scalars: original.scalars, booleans: original.booleans.map {
            $0.field == .hasRoute ? .init(.hasRoute, .literal(true)) : $0
        })
        let badInteraction = try ModalProjections(scalars: original.scalars, booleans: original.booleans.map {
            $0.field == .canInteract ? .init(.canInteract, .any([.read(.visible), .read(.closing)])) : $0
        })
        let badGeometry = try ModalProjections(scalars: original.scalars.map {
            $0.field == .x ? .init(.x, .literal(50)) : $0
        }, booleans: original.booleans)

        try assertRefutation(ModalLaws.route, model: model, projections: badRoute,
                             trace: [], state: .hidden)
        try assertRefutation(ModalLaws.interaction, model: model, projections: badInteraction,
                             trace: [.present, .tick, .tick, .dismiss], state: .closing)
        try assertRefutation(ModalLaws.containment, model: model, projections: badGeometry,
                             trace: [], state: .hidden)
        XCTAssertNotNil(try ModalExample.observe(.hidden, projections: badRoute).route.destination)
        XCTAssertTrue(try ModalExample.observe(.closing, projections: badInteraction).canInteract)
        XCTAssertEqual(try ModalExample.observe(.hidden, projections: badGeometry).panel?.x, 50)
    }

    func testTransitionMutationsAreReplayable() throws {
        let original = try ModalExample.model()
        let wrongReversal = try replacing(original, from: .openingHalf, action: .dismiss, to: .hidden)
        let wrongCompletion = try replacing(original, from: .openingHalf, action: .tick, to: .openingHalf)
        try assertRefutation(ModalLaws.reversal, model: wrongReversal, projections: ModalExample.projections,
                             trace: [.present, .tick, .dismiss], state: .hidden)
        try assertRefutation(ModalLaws.completion, model: wrongCompletion, projections: ModalExample.projections,
                             trace: [.present, .tick, .tick], state: .openingHalf)
    }

    func testBoundsDoNotEvaluateLawsBeyondTheTraceLimit() throws {
        let model = try replacing(ModalExample.model(), from: .openingHalf, action: .dismiss, to: .hidden)
        let projections = ModalExample.projections
        XCTAssertEqual(try Explorer.check(model, projections: projections, law: ModalLaws.reversal,
                                          maxDepth: 2).status, .bounded)
        XCTAssertEqual(try Explorer.check(model, projections: projections, law: ModalLaws.reversal,
                                          maxDepth: 3).status, .refuted)
        XCTAssertEqual(try Explorer.check(model, projections: projections, law: ModalLaws.completion,
                                          maxDepth: 1).status, .bounded)
        XCTAssertEqual(try Explorer.check(model, projections: projections, law: ModalLaws.route,
                                          maxDepth: 1, maxStates: 1).status, .unknown)
    }

    func testInvalidExpressionsAreRejectedEvenInInactiveBranches() throws {
        let model = try ModalExample.model()
        let invalidLaw = ModalLaw(id: "bad-scope", requirement: "Fixture", scope: .state,
                                  predicate: .any([.literal(true), .read(.actionIs(.tick))]))
        XCTAssertThrowsError(try Explorer.check(model, projections: ModalExample.projections, law: invalidLaw))
        XCTAssertThrowsError(try ModalProjections(scalars: [
            .init(.x, .select(.literal(true), then: .literal(0), otherwise: .read(.x))),
        ], booleans: []))
        XCTAssertThrowsError(try ModalProjections(scalars: [.init(.x, .literal(.nan))], booleans: []))
        let overflow = try ModalProjections(scalars: [
            .init(.x, .multiply(.literal(.greatestFiniteMagnitude), .literal(2))),
        ], booleans: [])
        XCTAssertThrowsError(try overflow.validate(states: [.hidden]))
        let unsupported = Data(#"{"callSwift":{}}"#.utf8)
        XCTAssertThrowsError(try CanonicalIR.decode(ModalProjections.Scalar.self, from: unsupported))
    }

    func testCanonicalIRNormalizesEdgesAndPreservesLiteralBits() throws {
        let model = try ModalExample.model()
        let reordered = try Model(states: model.states, actions: model.actions, initial: model.initial,
                                  transitions: model.transitions.reversed())
        let first = Artifact(model, projections: ModalExample.projections)
        let second = Artifact(reordered, projections: ModalExample.projections)
        let data = try CanonicalIR.encode(first)
        XCTAssertEqual(data, try CanonicalIR.encode(second))
        XCTAssertEqual(try CanonicalIR.hash(first), try CanonicalIR.hash(second))
        let decoded = try CanonicalIR.decode(Artifact.self, from: data)
        XCTAssertEqual(try decoded.validated().step(from: .closingHalf, action: .present), .openingHalf)
        XCTAssertEqual(data, try CanonicalIR.encode(decoded))
        XCTAssertThrowsError(try CanonicalIR.decode(Artifact.self, from: Data([32]) + data))

        let zero = ModalProjections.Scalar.literal(-0.0)
        let encoded = try CanonicalIR.encode(zero)
        let signedZero = try CanonicalIR.decode(ModalProjections.Scalar.self, from: encoded)
        XCTAssertEqual(try signedZero.evaluate(scalar: { _ in 1 }, boolean: { _ in false }).bitPattern,
                       (-0.0 as Double).bitPattern)
        XCTAssertNotEqual(try CanonicalIR.hash(zero), try CanonicalIR.hash(ModalProjections.Scalar.literal(0)))
    }

    private func replacing(_ model: Model, from: ModalState, action: ModalAction, to: ModalState) throws -> Model {
        try Model(states: model.states, actions: model.actions, initial: model.initial,
                  transitions: model.transitions.map { edge in
            edge.from == from && edge.action == action ? .init(from, action, to) : edge
        })
    }

    private func assertRefutation(_ expected: ModalLaw, model: Model, projections: ModalProjections,
                                  trace: [ModalAction], state: ModalState) throws {
        for law in ModalLaws.all {
            let result = try Explorer.check(model, projections: projections, law: law)
            if law.id == expected.id {
                XCTAssertEqual(result.status, .refuted, law.id)
                XCTAssertEqual(result.counterexample, trace, law.id)
                let artifact = Artifact(model, projections: projections)
                let replay = try Replay(model: artifact, law: law, assumptions: ["fixture"], result: result)
                let decoded = try CanonicalIR.decode(Replay.self, from: CanonicalIR.encode(replay))
                XCTAssertEqual(try decoded.replay(), state)
            } else {
                XCTAssertEqual(result.status, .exhaustive, law.id)
            }
        }
    }
}
