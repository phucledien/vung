import Foundation
import XCTest
import VungIR
import VungLaws
import VungRuntime
import VungWorkbenchExample

final class GuardedModelTests: XCTestCase {
    private func counter(guarded: Bool) throws -> Model {
        try Model(ModelSpec(
            id: "counter",
            state: [StateDecl("count", .int(min: 0, max: 2), initial: 0)],
            events: [EventDecl("increment")],
            effects: [EffectDecl("announce", [ParameterDecl("previous", .int(min: 0, max: 2))])],
            transitions: [Transition("increment", on: "increment", when: guarded ? .state("count") < 2 : true,
                                     set: ["count": .state("count") + 1],
                                     emit: [Emit("announce", ["previous": .state("count")])])]
        ))
    }

    func testUpdatesReadThePreState() throws {
        let model = try Model(ModelSpec(
            id: "swap",
            state: [StateDecl("x", .int(min: 0, max: 9), initial: 1), StateDecl("y", .int(min: 0, max: 9), initial: 2)],
            events: [EventDecl("swap")],
            transitions: [Transition("swap", on: "swap", set: ["x": .state("y"), "y": .state("x")])]
        ))
        guard case .accepted(let step) = model.dispatch(Event("swap"), in: model.initial) else { return XCTFail() }
        XCTAssertEqual(step.state, ModelState(["x": 2, "y": 1]))
    }

    func testBlockedEventChangesNothingAndEmitsNothing() throws {
        var runtime = ModelRuntime(model: try counter(guarded: true))
        guard case .accepted(let first) = runtime.dispatch(Event("increment")) else { return XCTFail() }
        XCTAssertEqual(first.effects, [EffectRequest("announce", ["previous": 0])])
        runtime.dispatch(Event("increment"))
        XCTAssertEqual(runtime.dispatch(Event("increment")), .blocked)
        XCTAssertEqual(runtime.state, ModelState(["count": 2]))
    }

    func testValueOutsideItsSortTrapsWithoutCommitting() throws {
        var runtime = ModelRuntime(model: try counter(guarded: false))
        runtime.dispatch(Event("increment"))
        runtime.dispatch(Event("increment"))
        XCTAssertEqual(runtime.dispatch(Event("increment")),
                       .trap(.outOfRange(transition: "increment", target: "count")))
        XCTAssertEqual(runtime.state, ModelState(["count": 2]))
    }

    func testOverlappingRulesTrapAndBadInputNeverReachesARule() throws {
        let model = try Model(ModelSpec(
            id: "overlap",
            state: [StateDecl("on", .bool, initial: false)],
            events: [EventDecl("set", [ParameterDecl("level", .int(min: 1, max: 2))])],
            transitions: [Transition("a", on: "set", set: ["on": true]),
                          Transition("b", on: "set", when: .param("level") .== 2, set: ["on": false])]
        ))
        XCTAssertEqual(model.dispatch(Event("set", ["level": 2]), in: model.initial),
                       .trap(.ambiguous(transitions: ["a", "b"])))
        guard case .accepted = model.dispatch(Event("set", ["level": 1]), in: model.initial) else { return XCTFail() }
        for bad in [Event("set", ["level": 3]), Event("set"), Event("set", ["level": true]), Event("unknown")] {
            guard case .invalidEvent = model.dispatch(bad, in: model.initial) else { return XCTFail("\(bad)") }
        }
    }

    func testOverflowIsAnErrorNotAFalsePredicate() {
        let huge = Expr.literal(.int(.max)) + 1
        XCTAssertThrowsError(try (huge .== 0).evaluate(state: ModelState([:]))) {
            XCTAssertEqual($0 as? EvaluationError, .overflow)
        }
        XCTAssertEqual(try (false && (huge .== 0)).evaluate(state: ModelState([:])), false)
    }

    func testValidationRejectsMalformedModels() {
        func spec(_ change: (inout ModelSpec) -> Void) -> ModelSpec {
            var spec = GuardedCheckout.spec
            change(&spec)
            return spec
        }
        func issue(_ spec: ModelSpec) -> ModelIssue? {
            do { _ = try Model(spec); return nil } catch { return error as? ModelIssue }
        }
        XCTAssertNil(issue(GuardedCheckout.spec))
        XCTAssertEqual(issue(spec { $0.semantics = "finite-table-v0" }), .unsupportedSemantics("finite-table-v0"))
        XCTAssertEqual(issue(spec { $0.transitions.append($0.transitions[0]) }), .duplicateID("add"))
        XCTAssertEqual(issue(spec { $0.state[1].initial = 4 }), .initialOutOfDomain("quantity"))
        XCTAssertEqual(issue(spec { $0.transitions[0].guard = .state("missing") .== 1 }), .unknownReference("missing"))
        XCTAssertEqual(issue(spec { $0.transitions[0].guard = .state("quantity") }), .illTyped("add.guard"))
        XCTAssertEqual(issue(spec { $0.transitions[0].guard = .next("quantity") .== 1 }), .nextOutsidePrePostLaw("add.guard"))
        XCTAssertEqual(issue(spec { $0.transitions[2].updates[0].value = .tag("nowhere") }), .illTyped("open-cart.route"))
        XCTAssertEqual(issue(spec { $0.transitions[0].updates.append(Update("quantity", 0)) }),
                       .duplicateUpdate(transition: "add", field: "quantity"))
        XCTAssertEqual(issue(spec { $0.transitions[9].effects = [Emit("requestPayment")] }), .illTyped("submit.requestPayment"))
    }

    func testLawsCannotReadTheNextStateOutsidePrePost() throws {
        let model = try GuardedCheckout.model()
        for law in GuardedCheckout.laws { XCTAssertNoThrow(try law.validate(against: model)) }
        XCTAssertThrowsError(try Law.invariant("bad", "", .next("quantity") .== 0).validate(against: model))
        XCTAssertThrowsError(try Law.prePost("bad", "", on: "missing", true).validate(against: model))
        XCTAssertThrowsError(try Law.prePost("bad", "", .param("generation") .== 1).validate(against: model))
    }

    func testSpecRoundTripsThroughJSONAndRejectsUnknownOpcodes() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let bytes = try encoder.encode(GuardedCheckout.spec)
        XCTAssertEqual(try JSONDecoder().decode(ModelSpec.self, from: bytes), GuardedCheckout.spec)
        XCTAssertEqual(try encoder.encode(JSONDecoder().decode(ModelSpec.self, from: bytes)), bytes)
        let text = String(decoding: bytes, as: UTF8.self)
        XCTAssertTrue(text.contains(#"{"args":[{"state":"quantity"},{"lit":1}],"op":"add"}"#))
        let unknown = Data(text.replacingOccurrences(of: #""op":"add""#, with: #""op":"pow""#).utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(ModelSpec.self, from: unknown))
    }

    func testCheckoutSubmitEmitsThePaymentRequestForTheNewAttempt() throws {
        var runtime = ModelRuntime(model: try GuardedCheckout.model())
        for event in ["add", "openCart", "forward", "forward"] {
            guard case .accepted = runtime.dispatch(Event(event)) else { return XCTFail(event) }
        }
        guard case .accepted(let submitted) = runtime.dispatch(Event("submit")) else { return XCTFail() }
        XCTAssertEqual(submitted.effects, [EffectRequest("requestPayment", ["generation": 1])])
        guard case .accepted(let cancelled) = runtime.dispatch(Event("cancel")) else { return XCTFail() }
        XCTAssertEqual(cancelled.effects, [EffectRequest("cancelPayment", ["generation": 1])])
        runtime.dispatch(Event("submit"))
        let beforeLateReply = runtime.state
        XCTAssertEqual(runtime.dispatch(Event("reply", ["generation": 1, "succeeded": true])), .blocked)
        XCTAssertEqual(runtime.state, beforeLateReply)
        guard case .accepted = runtime.dispatch(Event("reply", ["generation": 2, "succeeded": true])) else { return XCTFail() }
        XCTAssertEqual(runtime.state["route"], "complete")
        XCTAssertEqual(runtime.state["receipts"], 1)
    }
}
