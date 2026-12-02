import SwiftUI
import VungSwiftUI
import VungModalExample

@main
struct ModalDemo: App {
    var body: some Scene {
        WindowGroup { ModalView() }
    }
}

struct ModalView: View {
    @StateObject private var store: ModelStore<ModalState, ModalAction>
    @State private var errorMessage: String?

    init() {
        // Static example model. Failure is a programmer error at app construction.
        do {
            let model = try ModalExample.model()
            _store = StateObject(wrappedValue: ModelStore(model: model))
        }
        catch { preconditionFailure("Invalid modal example: \(error)") }
    }

    var body: some View {
        VStack(spacing: 12) {
            Text("Vung · sampled modal").font(.headline)
            Text("State: \(store.state.rawValue)").monospaced()
            ZStack(alignment: .topLeading) {
                Color.gray.opacity(0.1)
                if ModalExample.route(store.state).destination != nil,
                   let panel = ModalExample.panel(store.state),
                   let progress = ModalExample.progress(store.state) {
                    VStack {
                        Text("Model-driven panel")
                        Text("Progress: \(progress.value, specifier: "%.1f")")
                        Button("Dismiss") { send(.dismiss) }
                            .disabled(!ModalExample.canInteract(store.state))
                    }
                    .frame(width: panel.width, height: panel.height)
                    .background(Color.blue.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .position(x: panel.x + panel.width / 2, y: panel.y + panel.height / 2)
                    .accessibilityIdentifier("modal-panel")
                }
            }
            .frame(width: 320, height: 640)
            HStack {
                Button("Present") { send(.present) }
                Button("Dismiss / reverse") { send(.dismiss) }
                Button("Tick") { send(.tick) }
            }
            Text("Manual ticks; no continuous animation guarantee.").font(.caption)
            if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
        }
        .padding()
    }

    private func send(_ action: ModalAction) {
        do { try store.send(action); errorMessage = nil }
        catch { errorMessage = String(describing: error) }
    }
}
