/// A typed expression tree. It is data: no closure or host-language control flow
/// takes part in a guard, an update or a law.
public indirect enum Expr: Hashable, Sendable {
    case literal(Value)
    /// A state field. In a transition and in a law this is the state before the event.
    case state(String)
    /// A state field after the event. Only pre/post laws may use it.
    case next(String)
    /// A parameter of the event being handled.
    case param(String)
    case not(Expr)
    case and([Expr])
    case or([Expr])
    case implies(Expr, Expr)
    case equal(Expr, Expr)
    case less(Expr, Expr)
    case lessOrEqual(Expr, Expr)
    case add(Expr, Expr)
    case subtract(Expr, Expr)
    case multiply(Expr, Expr)
    case ifThenElse(Expr, Expr, Expr)
}

public enum EvaluationError: Error, Hashable, Sendable {
    /// Checked 64-bit integer arithmetic left the representable range.
    case overflow
    case unbound(String)
    case illTyped
}

extension Expr {
    /// Evaluates against a pre-state. `and`, `or` and `implies` short-circuit left to right.
    /// A failure is an error, never a false predicate.
    public func evaluate(state: ModelState, parameters: [String: Value] = [:],
                         next: ModelState? = nil) throws -> Value {
        func value(_ expression: Expr) throws -> Value {
            try expression.evaluate(state: state, parameters: parameters, next: next)
        }
        func bool(_ expression: Expr) throws -> Bool {
            guard case .bool(let flag) = try value(expression) else { throw EvaluationError.illTyped }
            return flag
        }
        func int(_ expression: Expr) throws -> Int64 {
            guard case .int(let number) = try value(expression) else { throw EvaluationError.illTyped }
            return number
        }
        func checked(_ result: (partialValue: Int64, overflow: Bool)) throws -> Value {
            guard !result.overflow else { throw EvaluationError.overflow }
            return .int(result.partialValue)
        }

        switch self {
        case .literal(let constant):
            return constant
        case .state(let id):
            guard let found = state[id] else { throw EvaluationError.unbound(id) }
            return found
        case .next(let id):
            guard let found = next?[id] else { throw EvaluationError.unbound(id) }
            return found
        case .param(let id):
            guard let found = parameters[id] else { throw EvaluationError.unbound(id) }
            return found
        case .not(let operand):
            return .bool(try !bool(operand))
        case .and(let operands):
            for operand in operands {
                if try !bool(operand) { return .bool(false) }
            }
            return .bool(true)
        case .or(let operands):
            for operand in operands {
                if try bool(operand) { return .bool(true) }
            }
            return .bool(false)
        case .implies(let premise, let conclusion):
            if try !bool(premise) { return .bool(true) }
            return .bool(try bool(conclusion))
        case .equal(let lhs, let rhs):
            let (left, right) = (try value(lhs), try value(rhs))
            switch (left, right) {
            case (.bool, .bool), (.int, .int), (.tag, .tag): return .bool(left == right)
            default: throw EvaluationError.illTyped
            }
        case .less(let lhs, let rhs):
            return .bool(try int(lhs) < int(rhs))
        case .lessOrEqual(let lhs, let rhs):
            return .bool(try int(lhs) <= int(rhs))
        case .add(let lhs, let rhs):
            return try checked(int(lhs).addingReportingOverflow(int(rhs)))
        case .subtract(let lhs, let rhs):
            return try checked(int(lhs).subtractingReportingOverflow(int(rhs)))
        case .multiply(let lhs, let rhs):
            return try checked(int(lhs).multipliedReportingOverflow(by: int(rhs)))
        case .ifThenElse(let condition, let yes, let no):
            return try bool(condition) ? value(yes) : value(no)
        }
    }
}

extension Expr: Codable {
    private enum Key: String, CodingKey { case lit, state, next, param, op, args }

    private var operation: (name: String, arguments: [Expr])? {
        switch self {
        case .literal, .state, .next, .param: nil
        case .not(let operand): ("not", [operand])
        case .and(let operands): ("and", operands)
        case .or(let operands): ("or", operands)
        case .implies(let lhs, let rhs): ("implies", [lhs, rhs])
        case .equal(let lhs, let rhs): ("eq", [lhs, rhs])
        case .less(let lhs, let rhs): ("lt", [lhs, rhs])
        case .lessOrEqual(let lhs, let rhs): ("le", [lhs, rhs])
        case .add(let lhs, let rhs): ("add", [lhs, rhs])
        case .subtract(let lhs, let rhs): ("sub", [lhs, rhs])
        case .multiply(let lhs, let rhs): ("mul", [lhs, rhs])
        case .ifThenElse(let condition, let yes, let no): ("if", [condition, yes, no])
        }
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: Key.self)
        let keys = Set(container.allKeys.map(\.rawValue))
        if keys == ["lit"] { self = .literal(try container.decode(Value.self, forKey: .lit)); return }
        if keys == ["state"] { self = .state(try container.decode(String.self, forKey: .state)); return }
        if keys == ["next"] { self = .next(try container.decode(String.self, forKey: .next)); return }
        if keys == ["param"] { self = .param(try container.decode(String.self, forKey: .param)); return }
        guard keys == ["op", "args"] else {
            throw DecodingError.dataCorrupted(.init(codingPath: container.codingPath,
                                                    debugDescription: "Expected one expression form."))
        }
        let name = try container.decode(String.self, forKey: .op)
        let arguments = try container.decode([Expr].self, forKey: .args)
        switch (name, arguments.count) {
        case ("not", 1): self = .not(arguments[0])
        case ("and", _): self = .and(arguments)
        case ("or", _): self = .or(arguments)
        case ("implies", 2): self = .implies(arguments[0], arguments[1])
        case ("eq", 2): self = .equal(arguments[0], arguments[1])
        case ("lt", 2): self = .less(arguments[0], arguments[1])
        case ("le", 2): self = .lessOrEqual(arguments[0], arguments[1])
        case ("add", 2): self = .add(arguments[0], arguments[1])
        case ("sub", 2): self = .subtract(arguments[0], arguments[1])
        case ("mul", 2): self = .multiply(arguments[0], arguments[1])
        case ("if", 3): self = .ifThenElse(arguments[0], arguments[1], arguments[2])
        default:
            throw DecodingError.dataCorruptedError(forKey: .op, in: container,
                                                   debugDescription: "Unknown opcode or arity: \(name)/\(arguments.count)")
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: Key.self)
        switch self {
        case .literal(let constant): try container.encode(constant, forKey: .lit)
        case .state(let id): try container.encode(id, forKey: .state)
        case .next(let id): try container.encode(id, forKey: .next)
        case .param(let id): try container.encode(id, forKey: .param)
        default:
            let operation = self.operation!
            try container.encode(operation.name, forKey: .op)
            try container.encode(operation.arguments, forKey: .args)
        }
    }
}

// Builders. Each returns a tree node; none inspects a concrete value.
extension Expr: ExpressibleByBooleanLiteral, ExpressibleByIntegerLiteral {
    public init(booleanLiteral value: Bool) { self = .literal(.bool(value)) }
    public init(integerLiteral value: Int64) { self = .literal(.int(value)) }

    public static func tag(_ name: String) -> Expr { .literal(.tag(name)) }

    public static prefix func ! (operand: Expr) -> Expr { .not(operand) }
    public static func && (lhs: Expr, rhs: Expr) -> Expr { .and([lhs, rhs]) }
    public static func || (lhs: Expr, rhs: Expr) -> Expr { .or([lhs, rhs]) }
    public static func .== (lhs: Expr, rhs: Expr) -> Expr { .equal(lhs, rhs) }
    public static func .!= (lhs: Expr, rhs: Expr) -> Expr { .not(.equal(lhs, rhs)) }
    public static func < (lhs: Expr, rhs: Expr) -> Expr { .less(lhs, rhs) }
    public static func <= (lhs: Expr, rhs: Expr) -> Expr { .lessOrEqual(lhs, rhs) }
    public static func > (lhs: Expr, rhs: Expr) -> Expr { .less(rhs, lhs) }
    public static func >= (lhs: Expr, rhs: Expr) -> Expr { .lessOrEqual(rhs, lhs) }
    public static func + (lhs: Expr, rhs: Expr) -> Expr { .add(lhs, rhs) }
    public static func - (lhs: Expr, rhs: Expr) -> Expr { .subtract(lhs, rhs) }
    public static func * (lhs: Expr, rhs: Expr) -> Expr { .multiply(lhs, rhs) }
}
