import AppKit
import SwiftUI
import XCTest
import VungModalExample
import VungModalUI
import VungRuntime
import VungSwiftUI

final class ModalViewportTests: XCTestCase {
    @MainActor
    func testPanelGeometryThroughInterruptions() throws {
        let model = try ModalExample.model()
        let trace: [ModalAction] = [
            .dismiss, .present, .present, .dismiss, .present, .tick, .dismiss, .present,
            .tick, .dismiss, .present, .dismiss, .tick, .present, .dismiss, .tick, .tick,
        ]

        for size in [ModalViewport.modelSize, CGSize(width: 400, height: 720)] {
            let store = ModelStore(model: model)
            var machine = Machine(model: model)
            for (revision, action) in trace.enumerated() {
                try store.send(action)
                let state = try machine.send(action)
                XCTAssertEqual(store.state, state)
                let observed = ModalExample.observe(state)
                var measured: CGRect?
                let view = ModalViewport(state: store.state, size: size, dismiss: {},
                                         panelFrameChanged: { measured = $0 })
                let host = NSHostingView(rootView: view)
                host.frame = CGRect(origin: .zero, size: size)
                host.layoutSubtreeIfNeeded()
                host.displayIfNeeded()
                let context = "revision \(revision + 1), \(state.rawValue), viewport \(size)"
                if observed.route.destination != nil {
                    let panel = try XCTUnwrap(observed.panel, context)
                    let frame = try XCTUnwrap(measured, context)
                    XCTAssertEqual(frame.minX, panel.x, accuracy: 0.5, context)
                    XCTAssertEqual(frame.minY, panel.y, accuracy: 0.5, context)
                    XCTAssertEqual(frame.width, panel.width, accuracy: 0.5, context)
                    XCTAssertEqual(frame.height, panel.height, accuracy: 0.5, context)
                } else {
                    XCTAssertNil(measured, context)
                }
            }
        }
    }
}
