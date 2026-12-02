import XCTest
import VungCore
import VungExplorer
import VungLogic
import VungRuntime
import VungWorkbenchExample

final class RecoveryTests: XCTestCase {
    func testCheckoutCanRecoverUnlessOnePendingPaymentIsTrapped() throws {
        let baseline = try Checkout.model()
        let law = Checkout.recoveryLaw(for: baseline)
        let safe = try Explorer.checkRecovery(baseline, law: law)
        XCTAssertEqual(safe.status, .exhaustive)
        XCTAssertTrue(safe.graphClosed)
        XCTAssertEqual(safe.visitedStates, 120)
        XCTAssertEqual(safe.checkedTransitions, 1_560)
        XCTAssertEqual(safe.reachableSources, 12)

        let path: [CheckoutAction] = [.add, .openCart, .forward, .forward, .submit]
        var order = Machine(model: baseline)
        for action in path { try order.send(action) }
        let trapped = order.state
        let mutant = try FiniteModel(states: baseline.states, actions: baseline.actions, initial: baseline.initial,
                                     transitions: baseline.transitions.filter { $0.from != trapped })
        let bad = try Explorer.checkRecovery(mutant, law: law)
        XCTAssertEqual(bad.status, .refuted)
        XCTAssertTrue(bad.graphClosed)
        XCTAssertEqual(bad.counterexample, path)
        var replay = Machine(model: mutant)
        for action in try XCTUnwrap(bad.counterexample) { try replay.send(action) }
        XCTAssertEqual(replay.state, trapped)
        XCTAssertEqual(bad.violatingState, trapped)
        for action in mutant.actions { XCTAssertEqual(try replay.send(action), trapped) }

        let cutoff = try Explorer.checkRecovery(mutant, law: law, maxStates: 8)
        XCTAssertEqual(cutoff.status, .unknown)
        XCTAssertFalse(cutoff.graphClosed)
        XCTAssertNil(cutoff.counterexample)
    }

    func testAnInfiniteRetryCycleCanStillOfferAnExit() throws {
        let model = try FiniteModel(states: [0, 1, 2, 3], actions: ["retry", "finish"], initial: 0,
                                    transitions: [.init(0, "retry", 1), .init(1, "retry", 0), .init(1, "finish", 2)])
        // State 3 is a declared, unreachable source. State 2 reaches itself in zero steps.
        let law = FiniteRecoveryLaw(id: "recover", requirement: "Recovery is possible.",
                                    sources: [0, 2, 3], destinations: [2])
        let result = try Explorer.checkRecovery(model, law: law)
        XCTAssertEqual(result.status, .exhaustive)
        XCTAssertEqual(result.reachableSources, 2)

        let noExit = try FiniteModel(states: model.states, actions: model.actions, initial: model.initial,
                                     transitions: model.transitions.filter { $0.action != "finish" })
        let stuck = try Explorer.checkRecovery(noExit, law: law)
        XCTAssertEqual(stuck.status, .refuted)
        XCTAssertEqual(stuck.counterexample, [])
        XCTAssertEqual(stuck.violatingState, 0)

        let inactive = FiniteRecoveryLaw(id: law.id, requirement: law.requirement, sources: [3], destinations: [2])
        let vacuous = try Explorer.checkRecovery(model, law: inactive)
        XCTAssertEqual(vacuous.status, .unknown)
        XCTAssertTrue(vacuous.graphClosed)
        XCTAssertEqual(vacuous.reachableSources, 0)
    }
}
