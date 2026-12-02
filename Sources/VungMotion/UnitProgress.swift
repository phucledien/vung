public struct UnitProgress: Equatable, Sendable {
    public let value: Double

    public init?(_ value: Double) {
        guard value.isFinite, (0...1).contains(value) else { return nil }
        self.value = value
    }
}

/// Evaluates one sample. This is not a continuous-time or floating-point proof.
public enum LinearMotion {
    public static func sample(from: Double, to: Double, at progress: UnitProgress) -> Double? {
        guard from.isFinite, to.isFinite else { return nil }
        let value = (1 - progress.value) * from + progress.value * to
        return value.isFinite ? value : nil
    }
}
