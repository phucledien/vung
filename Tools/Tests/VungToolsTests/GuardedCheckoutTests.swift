import Foundation
import XCTest
import VungExplorer
import VungIR
import VungLaws
import VungVerification
import VungWorkbenchExample

final class GuardedCheckoutTests: XCTestCase {
    private func law(_ id: String) -> Law { GuardedCheckout.laws.first { $0.id == id }! }

    private func mutated(_ id: String, _ change: (inout Transition) -> Void) throws -> Model {
        var spec = GuardedCheckout.spec
        let position = spec.transitions.firstIndex { $0.id == id }!
        change(&spec.transitions[position])
        return try Model(spec)
    }

    func testEveryLawClosesTheReachableGraph() throws {
        let model = try GuardedCheckout.model()
        XCTAssertEqual(GuardedCheckout.laws.count, 6)
        XCTAssertTrue(GuardedCheckout.laws.allSatisfy { $0.assumptions == GuardedCheckout.assumptions })
        for law in GuardedCheckout.laws {
            let result = try ModelExplorer.check(model, law: law)
            XCTAssertEqual(result.status, .exhaustive, law.id)
            XCTAssertEqual(result.visitedStates, 120, law.id)
            XCTAssertGreaterThan(result.activations, 0, law.id)
            XCTAssertEqual(result.acceptedTransitions + result.blockedEvents, 120 * 13, law.id)
        }
    }

    /// The guarded model and the hand-enumerated table must reach exactly the same states.
    func testReachableStatesMatchTheFiniteTable() throws {
        let guarded = try XCTUnwrap(try ModelExplorer.reachableStates(GuardedCheckout.model()))
        let table = try Checkout.model().states
        func row(_ fields: [Value]) -> String { fields.map(\.description).joined(separator: "|") }
        let fromGuarded = Set(guarded.map { state in
            row(["route", "quantity", "delivery", "generation", "active", "receipts"].map { state[$0]! })
        })
        let fromTable = Set(table.map { state in
            row([.tag(state.route.rawValue), .int(Int64(state.quantity)), .tag(state.delivery.rawValue),
                 .int(Int64(state.request.generation)), .bool(state.request.active != nil), .int(Int64(state.receipts))])
        })
        XCTAssertEqual(guarded.count, 120)
        XCTAssertEqual(fromGuarded, fromTable)
    }

    /// Edge by edge: every table action from every state lands where the guarded event lands.
    /// A blocked event must correspond to a table entry that leaves the state unchanged.
    func testEveryTransitionMatchesTheFiniteTable() throws {
        let table = try Checkout.model()
        let guarded = try GuardedCheckout.model()
        func translate(_ state: CheckoutState) -> ModelState {
            ModelState(["route": .tag(state.route.rawValue), "quantity": .int(Int64(state.quantity)),
                        "delivery": .tag(state.delivery.rawValue), "generation": .int(Int64(state.request.generation)),
                        "active": .bool(state.request.active != nil), "receipts": .int(Int64(state.receipts))])
        }
        func translate(_ action: CheckoutAction) -> Event {
            switch action {
            case .standard, .express: Event("chooseDelivery", ["option": .tag(action.rawValue)])
            case .successFirst: Event("reply", ["generation": 1, "succeeded": true])
            case .successSecond: Event("reply", ["generation": 2, "succeeded": true])
            case .failureFirst: Event("reply", ["generation": 1, "succeeded": false])
            case .failureSecond: Event("reply", ["generation": 2, "succeeded": false])
            default: Event(action.rawValue)
            }
        }
        XCTAssertEqual(Set(table.actions.map(translate)), Set(try guarded.admissibleEvents()))
        var accepted = 0
        for state in table.states {
            for action in table.actions {
                let expected = translate(try table.step(from: state, action: action))
                switch guarded.dispatch(translate(action), in: translate(state)) {
                case .accepted(let step):
                    accepted += 1
                    XCTAssertEqual(step.state, expected, "\(state) \(action)")
                case .blocked:
                    XCTAssertEqual(translate(state), expected, "\(state) \(action)")
                case let other:
                    XCTFail("\(state) \(action): \(other)")
                }
            }
        }
        XCTAssertEqual(accepted, 294)
    }

    func testAcceptingAStaleReplyIsRefutedAndReplays() throws {
        let model = try mutated("reply-success") {
            $0.guard = (.state("route") .== .tag("submitting")) && .param("succeeded")
        }
        let result = try ModelExplorer.check(model, law: law("checkout.stale-reply"))
        XCTAssertEqual(result.status, .refuted)
        // Shortest witness: a reply naming an attempt that has not started yet.
        XCTAssertEqual(result.counterexample?.map(\.id), ["add", "openCart", "forward", "forward", "submit", "reply"])
        XCTAssertEqual(result.counterexample?.last, Event("reply", ["generation": 2, "succeeded": true]))

        let witness = try ModelWitness(model: model, law: law("checkout.stale-reply"), result: result)
        let bytes = try CanonicalIR.encode(witness)
        XCTAssertEqual(try CanonicalIR.decode(ModelWitness.self, from: bytes).replay(), result.violatingState)

        // The same events do not violate the unmodified model, so a swapped model must not replay.
        let text = String(decoding: bytes, as: UTF8.self)
        let original = String(decoding: try CanonicalIR.encode(GuardedCheckout.spec), as: UTF8.self)
        let swapped = text.replacingOccurrences(of: String(decoding: try CanonicalIR.encode(model.spec), as: UTF8.self),
                                                with: original)
        XCTAssertNotEqual(swapped, text)
        XCTAssertThrowsError(try CanonicalIR.decode(ModelWitness.self, from: Data(swapped.utf8)).replay())
    }

    func testEachInjectedBugIsCaughtByItsLaw() throws {
        let emptyOrder = try mutated("cart-forward") { $0.guard = .state("route") .== .tag("cart") }
        let nonempty = try ModelExplorer.check(emptyOrder, law: law("checkout.nonempty-order"))
        XCTAssertEqual(nonempty.status, .refuted)
        XCTAssertEqual(nonempty.counterexample, [Event("openCart"), Event("forward")])

        // Widen the sort so the law, not a range trap, is what catches an unbounded cart.
        var oversized = GuardedCheckout.spec
        oversized.state[oversized.state.firstIndex { $0.id == "quantity" }!].sort = .int(min: 0, max: 5)
        oversized.transitions[oversized.transitions.firstIndex { $0.id == "add" }!].guard = .state("route") .== .tag("catalog")
        let quantity = try ModelExplorer.check(Model(oversized), law: law("checkout.quantity"))
        XCTAssertEqual(quantity.status, .refuted)
        XCTAssertEqual(quantity.reason, "Reachable state violates the invariant.")
        XCTAssertEqual(quantity.counterexample, Array(repeating: Event("add"), count: 4))

        let keepsRequest = try mutated("cancel") { $0.updates.removeAll { $0.target == "active" } }
        XCTAssertEqual(try ModelExplorer.check(keepsRequest, law: law("checkout.active-request")).status, .refuted)

        let noReceipt = try mutated("reply-success") { $0.updates.removeAll { $0.target == "receipts" } }
        XCTAssertEqual(try ModelExplorer.check(noReceipt, law: law("checkout.single-receipt")).status, .refuted)

        var stuck = GuardedCheckout.spec
        stuck.transitions.removeAll { ["cancel", "reply-success", "reply-failure"].contains($0.id) }
        let recovery = try ModelExplorer.check(Model(stuck), law: law("checkout.recover"))
        XCTAssertEqual(recovery.status, .refuted)
        XCTAssertEqual(recovery.counterexample?.last, Event("submit"))
        XCTAssertNoThrow(try ModelWitness(model: Model(stuck), law: law("checkout.recover"), result: recovery))
    }

    func testAnUnguardedIncrementIsADefinednessViolationForEveryLaw() throws {
        let unbounded = try mutated("add") { $0.guard = true }
        for law in GuardedCheckout.laws {
            let result = try ModelExplorer.check(unbounded, law: law)
            XCTAssertEqual(result.status, .refuted, law.id)
            XCTAssertTrue(result.reason.hasPrefix("Definedness"), result.reason)
            XCTAssertEqual(result.counterexample, Array(repeating: Event("add"), count: 4))
            XCTAssertNoThrow(try ModelWitness(model: unbounded, law: law, result: result))
        }
    }

    func testBudgetsAndVacuityNeverReportClosure() throws {
        let model = try GuardedCheckout.model()
        XCTAssertEqual(try ModelExplorer.check(model, law: law("checkout.quantity"), maxStates: 10).status, .unknown)
        XCTAssertEqual(try ModelExplorer.check(model, law: law("checkout.quantity"), maxDepth: 2).status, .bounded)
        XCTAssertEqual(try ModelExplorer.check(model, law: law("checkout.quantity"), maxDepth: -1).status, .error)

        let neverCompletes = try mutated("reply-success") { $0.guard = false }
        let unused = Law.prePost("unused", "", on: "reply", .param("succeeded"))
        let vacuous = try ModelExplorer.check(neverCompletes, law: .canReach("vacuous", "", from: .state("receipts") .== 1,
                                                                             to: true))
        XCTAssertEqual(vacuous.status, .unknown)
        XCTAssertEqual(vacuous.activations, 0)
        XCTAssertEqual(try ModelExplorer.check(neverCompletes, law: unused).status, .refuted)
        let neverReplies = try mutated("reply-failure") { $0.guard = false }
        XCTAssertEqual(try ModelExplorer.check(Model({
            var spec = neverReplies.spec
            spec.transitions.removeAll { $0.id == "reply-success" }
            return spec
        }()), law: unused).status, .unknown)
    }
}
