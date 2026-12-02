public enum VungSpacing: Int, CaseIterable, Sendable {
    case compact = 4
    case tight = 8
    case standard = 16
    case roomy = 24
    case section = 32
}

public enum VungDesignTokens {
    public static let minimumTarget = 44.0
    public static let cardRadius = 20.0
    public static let controlRadius = 12.0
    public static let contentWidth = 680.0
    public static let contrastMinimum = 4.5
    public static let primary = SRGBColor(red: 0.31, green: 0.21, blue: 0.69)!
    public static let primaryPressed = SRGBColor(red: 0.24, green: 0.16, blue: 0.56)!
    public static let onPrimary = SRGBColor(red: 1, green: 1, blue: 1)!
}

public struct SRGBColor: Equatable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double
    public let luminance: RelativeLuminance

    public init?(red: Double, green: Double, blue: Double) {
        guard let luminance = RelativeLuminance(red: red, green: green, blue: blue) else { return nil }
        self.red = red
        self.green = green
        self.blue = blue
        self.luminance = luminance
    }
}

public struct RelativeLuminance: Equatable, Sendable {
    public let value: Double

    public init?(red: Double, green: Double, blue: Double) {
        guard [red, green, blue].allSatisfy({ $0.isFinite && (0...1).contains($0) }) else { return nil }
        func linear(_ component: Double) -> Double {
            component <= 0.04045 ? component / 12.92 : srgbPower((component + 0.055) / 1.055)
        }
        value = 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    public func contrast(against other: Self) -> Double {
        (max(value, other.value) + 0.05) / (min(value, other.value) + 0.05)
    }
}
