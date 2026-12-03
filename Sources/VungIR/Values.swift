/// Versioned semantics for guarded, parameterized transition models.
public enum VungIRSemantics {
    public static let version = "guarded-v1"
}

/// A finite sort. Every state field, event parameter and effect parameter has one.
public enum Sort: Hashable, Sendable {
    case bool
    case int(min: Int64, max: Int64)
    case enumeration([String])

    public func contains(_ value: Value) -> Bool {
        switch (self, value) {
        case (.bool, .bool): true
        case (.int(let min, let max), .int(let number)): min <= number && number <= max
        case (.enumeration(let cases), .tag(let tag)): cases.contains(tag)
        default: false
        }
    }

    /// Every member in a stable order, or nil when the sort has more than `limit` members.
    public func values(limit: Int = 4_096) -> [Value]? {
        switch self {
        case .bool:
            return [.bool(false), .bool(true)]
        case .int(let min, let max):
            guard min <= max else { return [] }
            let (span, overflow) = max.subtractingReportingOverflow(min)
            guard !overflow, span < Int64(limit) else { return nil }
            return (min...max).map(Value.int)
        case .enumeration(let cases):
            return cases.count <= limit ? cases.map(Value.tag) : nil
        }
    }
}

extension Sort: Codable {
    private enum Key: String, CodingKey { case kind, min, max, cases }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: Key.self)
        switch try container.decode(String.self, forKey: .kind) {
        case "bool": self = .bool
        case "int": self = .int(min: try container.decode(Int64.self, forKey: .min),
                                max: try container.decode(Int64.self, forKey: .max))
        case "enum": self = .enumeration(try container.decode([String].self, forKey: .cases))
        case let kind:
            throw DecodingError.dataCorruptedError(forKey: .kind, in: container, debugDescription: "Unknown sort: \(kind)")
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: Key.self)
        switch self {
        case .bool:
            try container.encode("bool", forKey: .kind)
        case .int(let min, let max):
            try container.encode("int", forKey: .kind)
            try container.encode(min, forKey: .min)
            try container.encode(max, forKey: .max)
        case .enumeration(let cases):
            try container.encode("enum", forKey: .kind)
            try container.encode(cases, forKey: .cases)
        }
    }
}

/// A concrete value. JSON form: `true`, `3` or `"cart"`.
public enum Value: Hashable, Sendable {
    case bool(Bool)
    case int(Int64)
    case tag(String)
}

extension Value: Codable {
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let flag = try? container.decode(Bool.self) { self = .bool(flag) }
        else if let number = try? container.decode(Int64.self) { self = .int(number) }
        else { self = .tag(try container.decode(String.self)) }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .bool(let flag): try container.encode(flag)
        case .int(let number): try container.encode(number)
        case .tag(let tag): try container.encode(tag)
        }
    }
}

extension Value: ExpressibleByBooleanLiteral, ExpressibleByIntegerLiteral, ExpressibleByStringLiteral {
    public init(booleanLiteral value: Bool) { self = .bool(value) }
    public init(integerLiteral value: Int64) { self = .int(value) }
    public init(stringLiteral value: String) { self = .tag(value) }
}

extension Value: CustomStringConvertible {
    public var description: String {
        switch self {
        case .bool(let flag): "\(flag)"
        case .int(let number): "\(number)"
        case .tag(let tag): tag
        }
    }
}

/// One complete assignment of the model's state fields.
public struct ModelState: Hashable, Sendable, Codable {
    public let fields: [String: Value]

    public init(_ fields: [String: Value]) { self.fields = fields }

    public subscript(field: String) -> Value? { fields[field] }

    public init(from decoder: any Decoder) throws {
        fields = try decoder.singleValueContainer().decode([String: Value].self)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(fields)
    }
}

/// An input to dispatch: an event ID and one value per declared parameter.
public struct Event: Hashable, Sendable, Codable {
    public let id: String
    public let arguments: [String: Value]

    public init(_ id: String, _ arguments: [String: Value] = [:]) {
        self.id = id
        self.arguments = arguments
    }
}

/// An effect requested by an accepted transition. Executing it is the adapter's job.
public struct EffectRequest: Hashable, Sendable, Codable {
    public let id: String
    public let arguments: [String: Value]

    public init(_ id: String, _ arguments: [String: Value] = [:]) {
        self.id = id
        self.arguments = arguments
    }
}
