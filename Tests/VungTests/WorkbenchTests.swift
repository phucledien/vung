import Foundation
import XCTest
import Vung
import VungConcurrency
import VungDesign
import VungLayout
import VungMotion
import VungRuntime
import VungWorkbenchExample

final class WorkbenchTests: XCTestCase {
    func testCheckoutRejectsOutOfOrderAndDuplicateReplies() throws {
        var machine = Machine(model: try Checkout.model())
        XCTAssertEqual(try machine.send(.openCart).route, .cart)
        XCTAssertEqual(try machine.send(.forward).route, .cart)
        for _ in 0..<5 { try machine.send(.add) }
        XCTAssertEqual(machine.state.quantity, Checkout.maxQuantity)
        for action in [CheckoutAction.forward, .express, .forward, .submit] { try machine.send(action) }
        XCTAssertEqual(machine.state.route, .submitting)
        XCTAssertEqual(machine.state.totalCents, 8_400)
        XCTAssertEqual(machine.state, try machine.send(.submit))
        XCTAssertEqual(try machine.send(.cancel).route, .retry)
        XCTAssertEqual(machine.state, try machine.send(.successFirst))
        XCTAssertEqual(try machine.send(.submit).request.active?.generation, 2)
        XCTAssertEqual(machine.state, try machine.send(.successFirst))
        XCTAssertEqual(try machine.send(.successSecond).route, .complete)
        XCTAssertEqual(try machine.send(.successSecond).receipts, 1)
        XCTAssertEqual(try machine.send(.failureSecond).route, .complete)
    }

    func testRequestGenerationGuardsBeforeMutation() throws {
        var slot = RequestSlot()
        let first = try slot.begin()
        XCTAssertThrowsError(try slot.begin())
        slot.cancel()
        let second = try slot.begin()
        XCTAssertThrowsError(try slot.finish(first))
        XCTAssertEqual(slot.active, second)
        try slot.finish(second)
        XCTAssertNil(slot.active)
        let malformed = Data(#"{"generation":1,"active":{"generation":2}}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(RequestSlot.self, from: malformed))
    }

    func testMotionReversesFromCurrentSample() throws {
        let hidden = try XCTUnwrap(UnitProgress(0))
        let shown = try XCTUnwrap(UnitProgress(1))
        let initial = try XCTUnwrap(InterruptibleMotion(start: hidden, target: shown, startedAt: 10, duration: 4))
        let reversed = try XCTUnwrap(initial.retarget(to: hidden, at: 11, fullDuration: 4))
        XCTAssertEqual(reversed.start, initial.sample(at: 11))
        XCTAssertEqual(reversed.sample(at: 11.5)?.value, 0.125)
        XCTAssertTrue(reversed.finished(at: 12))
        XCTAssertEqual(reversed.sample(at: 90), hidden)
        XCTAssertNil(reversed.sample(at: .infinity))
        XCTAssertEqual(try XCTUnwrap(initial.retarget(to: hidden, at: 11, fullDuration: 0)).sample(at: 11), hidden)
    }

    func testExactPanelMotionChecksItsCompositionAssumptions() throws {
        let viewport = try XCTUnwrap(IntegralRect(x: 0, y: 0, width: 320, height: 640))
        let start = try XCTUnwrap(IntegralRect(x: 15, y: 400, width: 280, height: 240))
        let end = try XCTUnwrap(IntegralRect(x: 20, y: 200, width: 280, height: 240))
        let motion = try XCTUnwrap(ContainedPanelMotion(viewport: viewport, from: start, to: end))
        let half = try XCTUnwrap(MotionFraction(500))
        XCTAssertEqual(motion.sample(at: half).x.numerator, 17_500)
        XCTAssertEqual(motion.sample(at: half).y.logicalPoints, 300)
        let outOfBounds = try XCTUnwrap(IntegralRect(x: 41, y: 200, width: 280, height: 240))
        XCTAssertNil(ContainedPanelMotion(viewport: viewport, from: start, to: outOfBounds))
        XCTAssertNil(IntegralRect(x: Int64.max, y: 0, width: 2, height: 1))
        XCTAssertNil(ExactLinearMotion.sample(from: Int64.max, to: 0, at: half))
        XCTAssertNil(MotionFraction(1_001))
    }

    func testPrimaryDesignTokensMeetTextContrast() {
        for background in [VungDesignTokens.primary, VungDesignTokens.primaryPressed] {
            XCTAssertGreaterThanOrEqual(VungDesignTokens.onPrimary.luminance.contrast(against: background.luminance),
                                        VungDesignTokens.contrastMinimum)
        }
    }
}
