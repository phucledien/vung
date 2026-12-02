import SwiftUI
import VungModalExample

private enum ModalCoordinates: Hashable {
    case viewport
}

public struct ModalViewport: View {
    public static let modelSize = CGSize(width: 320, height: 640)

    private let state: ModalState
    private let size: CGSize
    private let dismiss: () -> Void
    private let panelFrameChanged: (CGRect) -> Void

    public init(state: ModalState, size: CGSize = Self.modelSize, dismiss: @escaping () -> Void,
                panelFrameChanged: @escaping (CGRect) -> Void = { _ in }) {
        self.state = state
        self.size = size
        self.dismiss = dismiss
        self.panelFrameChanged = panelFrameChanged
    }

    public var body: some View {
        let observation = ModalExample.observe(state)
        ZStack(alignment: .topLeading) {
            Color.gray.opacity(0.1)
                .accessibilityHidden(true)
            if observation.route.destination == .modal, let panel = observation.panel, let progress = observation.progress {
                VStack {
                    Text("Model-driven panel")
                    Text("Progress: \(progress.value, specifier: "%.1f")")
                    Button("Dismiss", action: dismiss)
                        .disabled(!observation.canInteract)
                        .accessibilityIdentifier("modal-dismiss")
                }
                .frame(width: panel.width, height: panel.height)
                .background(Color.blue.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Modal panel")
                .accessibilityIdentifier("modal-panel")
                .allowsHitTesting(observation.canInteract)
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .named(ModalCoordinates.viewport))
                } action: { frame in
                    panelFrameChanged(frame)
                }
                .position(x: panel.x + panel.width / 2, y: panel.y + panel.height / 2)
            }
        }
        .frame(width: size.width, height: size.height)
        .coordinateSpace(name: ModalCoordinates.viewport)
    }
}
