public protocol ExpressionInputs: Sendable {
    associatedtype Scalar: Codable & Sendable
    associatedtype Boolean: Codable & Sendable
}

public enum ExpressionError: Error, Equatable {
    case nonfiniteScalar
    case missingProjection
    case invalidProjectionBindings
}

public struct Binary64: Codable, Sendable {
    public let value: Double

    fileprivate init(_ value: Double) { self.value = value }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let hex = try container.decode(String.self)
        guard hex.utf8.count == 16,
              hex.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }),
              let bits = UInt64(hex, radix: 16) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Expected lowercase binary64 bits.")
        }
        let number = Double(bitPattern: bits)
        guard number.isFinite else { throw ExpressionError.nonfiniteScalar }
        value = number
    }

    public func encode(to encoder: any Encoder) throws {
        guard value.isFinite else { throw ExpressionError.nonfiniteScalar }
        let hex = String(value.bitPattern, radix: 16)
        var container = encoder.singleValueContainer()
        try container.encode(String(repeating: "0", count: 16 - hex.count) + hex)
    }
}

public enum Expressions<Inputs: ExpressionInputs> {
    public indirect enum Scalar: Codable, Sendable {
        case constant(Binary64)
        case read(Inputs.Scalar)
        case add(Scalar, Scalar)
        case subtract(Scalar, Scalar)
        case multiply(Scalar, Scalar)
        case select(Boolean, then: Scalar, otherwise: Scalar)

        public static func literal(_ value: Double) -> Self { .constant(Binary64(value)) }

        public func evaluate(
            scalar: (Inputs.Scalar) throws -> Double,
            boolean: (Inputs.Boolean) throws -> Bool
        ) throws -> Double {
            func evaluate(_ expression: Scalar) throws -> Double {
                try expression.evaluate(scalar: scalar, boolean: boolean)
            }

            let value: Double
            switch self {
            case .constant(let number): value = number.value
            case .read(let input): value = try scalar(input)
            case .add(let lhs, let rhs): value = try evaluate(lhs) + evaluate(rhs)
            case .subtract(let lhs, let rhs): value = try evaluate(lhs) - evaluate(rhs)
            case .multiply(let lhs, let rhs): value = try evaluate(lhs) * evaluate(rhs)
            case .select(let condition, let yes, let no):
                value = try condition.holds(scalar: scalar, boolean: boolean) ? evaluate(yes) : evaluate(no)
            }
            guard value.isFinite else { throw ExpressionError.nonfiniteScalar }
            return value
        }

        public func validate(
            scalar: (Inputs.Scalar) throws -> Void,
            boolean: (Inputs.Boolean) throws -> Void = { _ in }
        ) throws {
            switch self {
            case .constant(let number):
                guard number.value.isFinite else { throw ExpressionError.nonfiniteScalar }
            case .read(let input):
                try scalar(input)
            case .add(let lhs, let rhs), .subtract(let lhs, let rhs), .multiply(let lhs, let rhs):
                try lhs.validate(scalar: scalar, boolean: boolean)
                try rhs.validate(scalar: scalar, boolean: boolean)
            case .select(let condition, let yes, let no):
                try condition.validate(scalar: scalar, boolean: boolean)
                try yes.validate(scalar: scalar, boolean: boolean)
                try no.validate(scalar: scalar, boolean: boolean)
            }
        }
    }

    public indirect enum Boolean: Codable, Sendable {
        case literal(Bool)
        case read(Inputs.Boolean)
        case not(Boolean)
        case all([Boolean])
        case any([Boolean])
        case equivalent(Boolean, Boolean)
        case equal(Scalar, Scalar)
        case lessThanOrEqual(Scalar, Scalar)

        public func holds(
            scalar: (Inputs.Scalar) throws -> Double,
            boolean: (Inputs.Boolean) throws -> Bool
        ) throws -> Bool {
            func evaluate(_ expression: Scalar) throws -> Double {
                try expression.evaluate(scalar: scalar, boolean: boolean)
            }

            func holds(_ expression: Boolean) throws -> Bool {
                try expression.holds(scalar: scalar, boolean: boolean)
            }

            switch self {
            case .literal(let value): return value
            case .read(let input): return try boolean(input)
            case .not(let predicate): return try !holds(predicate)
            case .all(let predicates): return try predicates.allSatisfy(holds)
            case .any(let predicates): return try predicates.contains(where: holds)
            case .equivalent(let lhs, let rhs): return try holds(lhs) == holds(rhs)
            case .equal(let lhs, let rhs): return try evaluate(lhs) == evaluate(rhs)
            case .lessThanOrEqual(let lhs, let rhs): return try evaluate(lhs) <= evaluate(rhs)
            }
        }

        public func validate(
            scalar: (Inputs.Scalar) throws -> Void,
            boolean: (Inputs.Boolean) throws -> Void = { _ in }
        ) throws {
            switch self {
            case .literal:
                break
            case .read(let input):
                try boolean(input)
            case .not(let predicate):
                try predicate.validate(scalar: scalar, boolean: boolean)
            case .all(let predicates), .any(let predicates):
                for predicate in predicates { try predicate.validate(scalar: scalar, boolean: boolean) }
            case .equivalent(let lhs, let rhs):
                try lhs.validate(scalar: scalar, boolean: boolean)
                try rhs.validate(scalar: scalar, boolean: boolean)
            case .equal(let lhs, let rhs), .lessThanOrEqual(let lhs, let rhs):
                try lhs.validate(scalar: scalar, boolean: boolean)
                try rhs.validate(scalar: scalar, boolean: boolean)
            }
        }
    }
}
