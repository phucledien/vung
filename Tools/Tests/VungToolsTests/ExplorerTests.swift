import XCTest
import VungCore
import VungLogic
import VungExplorer
import VungLean
import VungSMT
import VungRuntime
import VungModalExample

final class ExplorerTests: XCTestCase {
    func testClosesReachableGraph() throws {
        let result = try Explorer.check(ModalExample.model(), law: ModalExample.validity)
        XCTAssertEqual(result.status, .exhaustive)
        XCTAssertEqual(result.visitedStates, 6)
        XCTAssertEqual(result.checkedTransitions, 18)
        XCTAssertNil(result.counterexample)
    }

    func testMutantProducesReplayableCounterexample() throws {
        let original = try ModalExample.model()
        let edges = original.transitions.map {
            Transition($0.from, $0.action, $0.from == .openingHalf && $0.action == .dismiss ? .invalid : $0.to)
        }
        let mutant = try FiniteModel(states: original.states, actions: original.actions,
                                    initial: original.initial, transitions: edges)
        let result = try Explorer.check(mutant, law: ModalExample.validity)
        XCTAssertEqual(result.status, .refuted)
        let trace = try XCTUnwrap(result.counterexample)
        XCTAssertEqual(trace, [.present, .tick, .dismiss])
        var runtime = Machine(model: mutant)
        for action in trace { try runtime.send(action) }
        XCTAssertEqual(runtime.state, result.violatingState)
        XCTAssertFalse(ModalExample.validity.predicate.holds(in: runtime.state))
    }

    func testLimitsNeverBecomeProofs() throws {
        let model = try ModalExample.model()
        XCTAssertEqual(try Explorer.check(model, law: ModalExample.validity, maxDepth: 0).status, .bounded)
        XCTAssertEqual(try Explorer.check(model, law: ModalExample.validity, maxStates: 1).status, .unknown)
        XCTAssertEqual(try Explorer.check(model, law: ModalExample.validity, maxDepth: -1).status, .error)
        XCTAssertEqual(try Explorer.check(model, law: ModalExample.validity, maxStates: 0).status, .error)
        XCTAssertEqual(LeanBackend.availability.status, .unsupported)
        XCTAssertEqual(Z3Backend.availability.status, .unsupported)
    }

    func testInitialViolationAndUnreachableBadState() throws {
        let model = try ModalExample.model()
        let law = Invariant<ModalState>(id: "must-be-visible", requirement: "Negative fixture", predicate: .oneOf([.visible]))
        let result = try Explorer.check(model, law: law)
        XCTAssertEqual(result.status, .refuted)
        XCTAssertEqual(result.counterexample, [])
        let isolated = try FiniteModel(states: [0, 1], actions: [0], initial: 0, transitions: [])
        let valid = Invariant<Int>(id: "isolated", requirement: "Unreachable 1 excluded", predicate: .oneOf([0]))
        XCTAssertEqual(try Explorer.check(isolated, law: valid, maxDepth: 0).status, .exhaustive)
    }
}
