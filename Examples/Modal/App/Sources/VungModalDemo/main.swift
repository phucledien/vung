import SwiftUI
import VungSwiftUI
import VungModalExample
import VungModalUI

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
            ModalViewport(state: store.state, dismiss: { send(.dismiss) })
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
