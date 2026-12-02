public struct MotionFraction: Equatable, Sendable {
    public static let denominator: Int64 = 1_000
    public let numerator: Int64

    public init?(_ numerator: Int64) {
        guard (0...Self.denominator).contains(numerator) else { return nil }
        self.numerator = numerator
    }
}

public struct ExactMotionSample: Equatable, Sendable {
    public let numerator: Int64

    public var denominator: Int64 { MotionFraction.denominator }
    public var logicalPoints: Double { Double(numerator) / Double(denominator) }

    fileprivate init(numerator: Int64) { self.numerator = numerator }
}

public enum ExactLinearMotion {
    public static let endpointLimit: Int64 = 1_000_000

    public static func sample(from start: Int64, to end: Int64, at progress: MotionFraction) -> ExactMotionSample? {
        guard (-endpointLimit...endpointLimit).contains(start),
              (-endpointLimit...endpointLimit).contains(end) else { return nil }
        let remaining = MotionFraction.denominator - progress.numerator
        return ExactMotionSample(numerator: start * remaining + end * progress.numerator)
    }
}
