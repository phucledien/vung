import XCTest
import VungCore
import VungLogic
import VungLayout
import VungMotion
import VungRuntime
import VungModalExample

final class ModelTests: XCTestCase {
    func testRejectsMalformedIR() throws {
        typealias Model = FiniteModel<Int, Int>
        XCTAssertThrowsError(try Model(states: [], actions: [0], initial: 0, transitions: []))
        XCTAssertThrowsError(try Model(states: [0, 0], actions: [0], initial: 0, transitions: []))
        XCTAssertThrowsError(try Model(states: [0], actions: [0, 0], initial: 0, transitions: []))
        XCTAssertThrowsError(try Model(states: [0], actions: [0], initial: 1, transitions: []))
        XCTAssertThrowsError(try Model(states: [0], actions: [0], initial: 0, transitions: [.init(0, 0, 1)]))
        XCTAssertThrowsError(try Model(states: [0], actions: [0], initial: 0,
                                      transitions: [.init(0, 0, 0), .init(0, 0, 0)]))
        let model = try Model(states: [0], actions: [0], initial: 0, transitions: [])
        XCTAssertEqual(try model.step(from: 0, action: 0), 0)
        XCTAssertThrowsError(try model.step(from: 1, action: 0))
        XCTAssertThrowsError(try model.step(from: 0, action: 1))
    }

    func testModalSequenceAndInterruption() throws {
        var runtime = Machine(model: try ModalExample.model())
        let actions: [ModalAction] = [.dismiss, .present, .present, .tick, .dismiss, .present, .tick, .dismiss, .tick, .tick]
        let expected: [ModalState] = [.hidden, .opening, .opening, .openingHalf, .closingHalf, .openingHalf, .visible, .closing, .closingHalf, .hidden]
        for (action, state) in zip(actions, expected) {
            XCTAssertEqual(try runtime.send(action), state)
        }
    }

    func testModalProjectionContractsAtEveryDeclaredValidState() throws {
        let viewport = try XCTUnwrap(Rect(x: 0, y: 0, width: 320, height: 640))
        for state in ModalState.allCases where state != .invalid {
            XCTAssertTrue(viewport.contains(try XCTUnwrap(ModalExample.panel(state))))
            XCTAssertEqual(ModalExample.route(state).destination == nil, state == .hidden)
            XCTAssertEqual(ModalExample.canInteract(state), state == .visible)
            XCTAssertNotNil(ModalExample.progress(state))
        }
        XCTAssertNil(ModalExample.panel(.invalid))
        XCTAssertFalse(ModalExample.validity.predicate.holds(in: .invalid))
    }

    func testReversalPreservesSampledProgress() throws {
        let model = try ModalExample.model()
        for state in [ModalState.opening, .openingHalf] {
            XCTAssertEqual(ModalExample.progress(state), ModalExample.progress(try model.step(from: state, action: .dismiss)))
        }
        for state in [ModalState.closing, .closingHalf] {
            XCTAssertEqual(ModalExample.progress(state), ModalExample.progress(try model.step(from: state, action: .present)))
        }
    }

    func testNumericInputsRejectNonfiniteAndInvalidValues() throws {
        for value in [Double.nan, .infinity, -.infinity, -0.01, 1.01] { XCTAssertNil(UnitProgress(value)) }
        XCTAssertNil(Rect(x: 0, y: 0, width: -1, height: 1))
        XCTAssertNil(Rect(x: .greatestFiniteMagnitude, y: 0, width: .greatestFiniteMagnitude, height: 1))
        XCTAssertNil(LinearMotion.sample(from: .nan, to: 1, at: try XCTUnwrap(UnitProgress(0))))
        XCTAssertEqual(LinearMotion.sample(from: 400, to: 200, at: try XCTUnwrap(UnitProgress(0.5))), 300)
    }

    func testPredicateBooleanSemantics() {
        let p = StatePredicate<Int>.oneOf([1])
        XCTAssertTrue(StatePredicate.all([]).holds(in: 1))
        XCTAssertFalse(StatePredicate<Int>.any([]).holds(in: 1))
        XCTAssertTrue(StatePredicate.any([.not(p), p]).holds(in: 2))
        XCTAssertFalse(StatePredicate.all([p, .not(p)]).holds(in: 1))
    }
}
