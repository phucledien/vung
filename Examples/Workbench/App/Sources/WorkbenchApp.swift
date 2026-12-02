import SwiftUI
import VungDesign
import VungSwiftUI

@main
struct WorkbenchApp: App {
    var body: some Scene {
        WindowGroup {
            Workbench()
                #if os(macOS)
                .frame(minWidth: 620, minHeight: 560)
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 900, height: 700)
        #endif
    }
}

private enum Example: String, CaseIterable, Identifiable {
    case checkout = "Checkout"
    case motion = "Motion"
    case components = "Components"

    var id: Self { self }

    var icon: String {
        switch self {
        case .checkout: "cart"
        case .motion: "rectangle.bottomhalf.inset.filled"
        case .components: "square.grid.2x2"
        }
    }
}

private struct Workbench: View {
    @State private var selected: Example? = .checkout

    var body: some View {
        NavigationSplitView {
            List(Example.allCases, selection: $selected) { example in
                NavigationLink(value: example) {
                    Label(example.rawValue, systemImage: example.icon)
                        .accessibilityIdentifier("example-\(example.rawValue.lowercased())")
                }
            }
            .navigationTitle("Workbench")
        } detail: {
            Group {
                switch selected {
                case .checkout: CheckoutView()
                case .motion: MotionView()
                case .components: ComponentView()
                case nil: ContentUnavailableView("Choose an example", systemImage: "square.grid.2x2")
                }
            }
            .navigationTitle(selected?.rawValue ?? "Workbench")
        }
        .tint(VungAppearance.accent)
    }
}

struct ExamplePage<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CGFloat(VungSpacing.roomy.rawValue)) {
                VStack(alignment: .leading, spacing: CGFloat(VungSpacing.tight.rawValue)) {
                    Text(title).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                    Text(subtitle).font(.body).foregroundStyle(.secondary)
                }
                content()
            }
            .frame(maxWidth: VungDesignTokens.contentWidth, alignment: .leading)
            .padding(CGFloat(VungSpacing.roomy.rawValue))
            .frame(maxWidth: .infinity)
        }
    }
}
