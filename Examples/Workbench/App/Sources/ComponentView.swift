import SwiftUI
import VungDesign
import VungSwiftUI

struct ComponentView: View {
    @State private var editable = true
    @State private var saved = false

    var body: some View {
        ExamplePage(title: "Design-system controls",
                    subtitle: "Preview reusable controls with a shared type scale, spacing and interaction target.") {
            VungCard {
                VStack(alignment: .leading, spacing: CGFloat(VungSpacing.standard.rawValue)) {
                    Text("Notification settings").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    Toggle("Allow changes", isOn: $editable)
                        .accessibilityIdentifier("component-editable")
                        .onChange(of: editable) { _, _ in saved = false }
                    ViewThatFits(in: .horizontal) {
                        HStack { formActions }
                        VStack(alignment: .leading) { formActions }
                    }
                    if saved {
                        Label("Settings saved", systemImage: "checkmark.circle")
                            .accessibilityIdentifier("component-save-confirmation")
                    }
                }
            }
            VungCard {
                VStack(alignment: .leading, spacing: CGFloat(VungSpacing.standard.rawValue)) {
                    Text("Button design rules").font(.title3.bold()).accessibilityAddTraits(.isHeader)
                    LabeledContent("Minimum interaction target", value: "44 × 44 pt")
                    LabeledContent("Minimum normal-text contrast", value: "4.5:1")
                }
            }
        }
    }

    @ViewBuilder
    private var formActions: some View {
        Button("Save preference") { saved = true }
            .buttonStyle(VungButtonStyle())
            .disabled(!editable)
            .accessibilityIdentifier("component-save")
        Button("Reset") { saved = false; editable = true }
            .buttonStyle(VungButtonStyle(.secondary))
    }
}
