import XCTest
import VungCore
import VungExplorer
import VungRuntime
import VungWorkbenchExample

final class CheckoutContractTests: XCTestCase {
    func testGenerationTaggedTimeoutAcrossRetry() throws {
        var order = Machine(model: try Checkout.model())
        for action in [CheckoutAction.add, .openCart, .forward, .forward, .submit] {
            try order.send(action)
        }
        let first = try XCTUnwrap(order.state.request.active)
        let firstTimeout = try XCTUnwrap(CheckoutAction.timeout(for: first))
        XCTAssertEqual(try order.send(firstTimeout).route, .retry)
        let retry = try order.send(.submit)
        XCTAssertEqual(retry.request.active?.generation, 2)
        for action in [CheckoutAction.submit, .back, firstTimeout, .successFirst] {
            XCTAssertEqual(try order.send(action), retry)
        }
        let completed = try order.send(.successSecond)
        XCTAssertEqual(completed.receipts, 1)
        XCTAssertEqual(try order.send(.successSecond), completed)
        XCTAssertNil(CheckoutAction.timeout(for: .init(generation: 3)))
    }

    func testFailureAttributedToWrongGenerationIsRefutedAndReplayed() throws {
        let baseline = try Checkout.model()
        let projections = try FiniteProjections<CheckoutState, String, String>(scalars: [], booleans: [])
        let law = try XCTUnwrap(Checkout.laws(for: baseline).first { $0.id == "checkout.stale-reply" })

        // Simulate a decoder that swaps the two failure tokens before dispatch.
        let transitions = baseline.transitions.map { edge in
            switch edge.action {
            case .failureFirst: Transition(edge.from, CheckoutAction.failureSecond, edge.to)
            case .failureSecond: Transition(edge.from, CheckoutAction.failureFirst, edge.to)
            default: edge
            }
        }
        let candidate = try FiniteModel(states: baseline.states, actions: baseline.actions,
                                        initial: baseline.initial, transitions: transitions)
        let result = try Explorer.check(candidate, projections: projections, law: law)
        XCTAssertEqual(result.status, .refuted)
        XCTAssertEqual(result.counterexample, [.add, .openCart, .forward, .forward, .submit, .failureSecond])
        let witness = try Counterexample(model: ProjectedModel(candidate, projections: projections),
                                         law: law, assumptions: [], result: result)
        XCTAssertEqual(try witness.replay().route, .retry)
    }

    func testRemovingACallbackCannotRemoveItsLawObligation() throws {
        let baseline = try Checkout.model()
        let model = try FiniteModel(states: baseline.states,
                                    actions: baseline.actions.filter { $0 != .failureFirst },
                                    initial: baseline.initial,
                                    transitions: baseline.transitions.filter { $0.action != .failureFirst })
        let projections = try FiniteProjections<CheckoutState, String, String>(scalars: [], booleans: [])
        let law = try XCTUnwrap(Checkout.laws(for: model).first { $0.id == "checkout.stale-reply" })
        XCTAssertThrowsError(try Explorer.check(model, projections: projections, law: law)) { error in
            XCTAssertEqual(error as? ModelError, .unknownAction)
        }
    }
}
