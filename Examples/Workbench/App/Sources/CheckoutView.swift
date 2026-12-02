import SwiftUI
import VungDesign
import VungSwiftUI
import VungWorkbenchExample

struct CheckoutView: View {
    @State private var sessionID = UUID()

    var body: some View {
        CheckoutSession(reset: { sessionID = UUID() })
            .id(sessionID)
    }
}

private struct CheckoutSession: View {
    @StateObject private var store: ModelStore<CheckoutState, CheckoutAction>
    @State private var failure: String?
    let reset: () -> Void

    init(reset: @escaping () -> Void) {
        _store = StateObject(wrappedValue: ModelStore(model: try! Checkout.model()))
        self.reset = reset
    }

    var body: some View {
        ExamplePage(title: "Place an order",
                    subtitle: "Exercise cart limits, delivery routes, cancellation and late replies with a simulated checkout.") {
            routeIndicator
            VungCard {
                VStack(alignment: .leading, spacing: CGFloat(VungSpacing.standard.rawValue)) {
                    routeContent
                }
            }
            if let failure {
                Text(failure).foregroundStyle(.red).accessibilityIdentifier("checkout-error")
            }
        }
    }

    private var routeIndicator: some View {
        let route = switch store.state.route {
        case .catalog: "1 of 5 · Catalog"
        case .cart: "2 of 5 · Cart"
        case .delivery: "3 of 5 · Delivery"
        case .review, .submitting, .retry: "4 of 5 · Payment"
        case .complete: "5 of 5 · Receipt"
        }
        return Label(route, systemImage: "point.topleft.down.to.point.bottomright.curvepath")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
            .accessibilityIdentifier("checkout-route")
    }

    @ViewBuilder
    private var routeContent: some View {
        switch store.state.route {
        case .catalog:
            heading("Field notebook", detail: "Dot grid · A5 · \(price(2_400))")
            quantity
            action("View cart", .openCart)
        case .cart:
            heading("Your cart", detail: store.state.quantity == 0 ? "Add an item to continue." : "Field notebook")
            quantity
            action("Continue to delivery", .forward).disabled(store.state.quantity == 0)
            action("Back to catalog", .back, style: .secondary)
        case .delivery:
            heading("Delivery", detail: "Choose a delivery speed.")
            Picker("Speed", selection: Binding(get: { store.state.delivery },
                                                set: { send($0 == .standard ? .standard : .express) })) {
                Text("Standard · \(price(500))").tag(CheckoutDelivery.standard)
                Text("Express · \(price(1_200))").tag(CheckoutDelivery.express)
            }
            .pickerStyle(.inline)
            action("Review order", .forward)
            action("Back to cart", .back, style: .secondary)
        case .review, .retry:
            heading(store.state.route == .retry ? "Try payment again" : "Review payment",
                    detail: "\(store.state.quantity) items · \(store.state.delivery.rawValue.capitalized) delivery")
            LabeledContent("Total", value: price(store.state.totalCents)).font(.headline)
            if store.state.request.generation < Checkout.maxAttempts {
                action("Submit simulated payment", .submit)
            } else {
                Text("The two attempts for this order are used.").foregroundStyle(.secondary)
                Button("Start a new order", action: reset).buttonStyle(VungButtonStyle())
            }
            action("Edit delivery", .back, style: .secondary)
        case .submitting:
            heading("Payment pending", detail: "Choose a response to test the service boundary.")
            if let id = store.state.request.active,
               let success = CheckoutAction.response(for: id, succeeded: true),
               let failure = CheckoutAction.response(for: id, succeeded: false) {
                action("Return success", success)
                action("Return failure", failure, style: .secondary)
                action("Cancel this request", .cancel, style: .secondary)
                if id.generation == 2 {
                    action("Return late success from attempt 1", .successFirst, style: .secondary)
                }
            }
        case .complete:
            Label("Order complete", systemImage: "checkmark.circle.fill")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            LabeledContent("Receipt count", value: String(store.state.receipts))
            LabeledContent("Total", value: price(store.state.totalCents))
            Button("Start a new order", action: reset).buttonStyle(VungButtonStyle())
        }
    }

    private var quantity: some View {
        HStack(spacing: CGFloat(VungSpacing.standard.rawValue)) {
            Button(action: { send(.remove) }) {
                Image(systemName: "minus")
            }
            .buttonStyle(VungButtonStyle(.secondary))
            .accessibilityLabel("Remove notebook")
            .accessibilityIdentifier("checkout-remove")
            .disabled(store.state.quantity == 0)
            Text(store.state.quantity, format: .number)
                .font(.headline.monospacedDigit())
                .accessibilityLabel("Quantity \(store.state.quantity)")
            Button(action: { send(.add) }) {
                Image(systemName: "plus")
            }
            .buttonStyle(VungButtonStyle(.secondary))
            .accessibilityLabel("Add notebook")
            .accessibilityIdentifier("checkout-add")
            .disabled(store.state.quantity >= Checkout.maxQuantity)
        }
    }

    private func heading(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: CGFloat(VungSpacing.tight.rawValue)) {
            Text(title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
            Text(detail).foregroundStyle(.secondary)
        }
    }

    private func action(_ label: String, _ action: CheckoutAction, style: VungButtonStyle.Kind = .primary) -> some View {
        Button(label) { send(action) }
            .buttonStyle(VungButtonStyle(style))
            .accessibilityIdentifier("checkout-\(action.rawValue)")
    }

    private func price(_ cents: Int) -> String {
        (Decimal(cents) / 100).formatted(.currency(code: "USD"))
    }

    private func send(_ action: CheckoutAction) {
        do {
            try store.send(action)
            failure = nil
        } catch {
            failure = "The action could not be applied."
        }
    }
}
