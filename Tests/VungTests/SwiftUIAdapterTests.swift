#if canImport(SwiftUI)
import XCTest
import SwiftUI
import VungSwiftUI
import VungModalExample
import VungRuntime
#if canImport(AppKit)
import AppKit
#endif

final class SwiftUIAdapterTests: XCTestCase {
    @MainActor
    func testAdapterReplaysRuntimeTrace() throws {
        let model = try ModalExample.model()
        let store = ModelStore(model: model)
        var runtime = Machine(model: model)
        for action in [ModalAction.present, .tick, .dismiss, .present, .tick, .dismiss, .tick, .tick] {
            try store.send(action)
            XCTAssertEqual(store.state, try runtime.send(action))
        }
    }

    #if canImport(AppKit)
    @MainActor
    func testNativeHostingSmoke() throws {
        // Only native hosting/root-size evidence, not panel geometry or input conformance.
        let store = ModelStore(model: try ModalExample.model())
        let view = Text(store.state.rawValue).frame(width: 320, height: 640)
        let host = NSHostingView(rootView: view)
        host.layoutSubtreeIfNeeded()
        XCTAssertEqual(host.fittingSize.width, 320, accuracy: 0.5)
        XCTAssertEqual(host.fittingSize.height, 640, accuracy: 0.5)
    }
    #endif
}
#endif
