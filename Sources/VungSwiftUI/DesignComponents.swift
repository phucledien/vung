#if canImport(SwiftUI)
import SwiftUI
import VungDesign

public enum VungAppearance {
    public static let accent = color(VungDesignTokens.primary)

    public static func color(_ value: SRGBColor) -> Color {
        Color(red: value.red, green: value.green, blue: value.blue)
    }
}

public struct VungButtonStyle: ButtonStyle {
    public enum Kind: Sendable { case primary, secondary }

    private let kind: Kind
    @Environment(\.isEnabled) private var enabled

    public init(_ kind: Kind = .primary) {
        self.kind = kind
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .multilineTextAlignment(.center)
            .padding(.horizontal, CGFloat(VungSpacing.standard.rawValue))
            .padding(.vertical, CGFloat(VungSpacing.tight.rawValue))
            .frame(minWidth: VungDesignTokens.minimumTarget, minHeight: VungDesignTokens.minimumTarget)
            .foregroundStyle(foreground)
            .background(background(isPressed: configuration.isPressed),
                        in: RoundedRectangle(cornerRadius: VungDesignTokens.controlRadius))
            .contentShape(RoundedRectangle(cornerRadius: VungDesignTokens.controlRadius))
    }

    private var foreground: Color {
        guard enabled else { return .secondary }
        return kind == .primary ? VungAppearance.color(VungDesignTokens.onPrimary) : .primary
    }

    private func background(isPressed: Bool) -> Color {
        guard enabled else { return .secondary.opacity(0.1) }
        if kind == .primary {
            return isPressed ? VungAppearance.color(VungDesignTokens.primaryPressed) : VungAppearance.accent
        }
        return .secondary.opacity(isPressed ? 0.23 : 0.13)
    }
}

public struct VungCard<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) { self.content = content() }

    public var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(CGFloat(VungSpacing.roomy.rawValue))
            .background(.background, in: RoundedRectangle(cornerRadius: VungDesignTokens.cardRadius))
            .overlay {
                RoundedRectangle(cornerRadius: VungDesignTokens.cardRadius)
                    .strokeBorder(.secondary.opacity(0.24))
                    .allowsHitTesting(false)
            }
    }
}
#endif
