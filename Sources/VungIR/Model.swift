public struct StateDecl: Codable, Hashable, Sendable {
    public var id: String
    public var sort: Sort
    public var initial: Value

    public init(_ id: String, _ sort: Sort, initial: Value) {
        self.id = id
        self.sort = sort
        self.initial = initial
    }
}

public struct ParameterDecl: Codable, Hashable, Sendable {
    public var id: String
    public var sort: Sort

    public init(_ id: String, _ sort: Sort) {
        self.id = id
        self.sort = sort
    }
}

public struct EventDecl: Codable, Hashable, Sendable {
    public var id: String
    public var parameters: [ParameterDecl]

    public init(_ id: String, _ parameters: [ParameterDecl] = []) {
        self.id = id
        self.parameters = parameters
    }
}

public struct EffectDecl: Codable, Hashable, Sendable {
    public var id: String
    public var parameters: [ParameterDecl]

    public init(_ id: String, _ parameters: [ParameterDecl] = []) {
        self.id = id
        self.parameters = parameters
    }
}

public struct Update: Codable, Hashable, Sendable {
    public var target: String
    public var value: Expr

    public init(_ target: String, _ value: Expr) {
        self.target = target
        self.value = value
    }
}

public struct Emit: Codable, Hashable, Sendable {
    public struct Argument: Codable, Hashable, Sendable {
        public var parameter: String
        public var value: Expr
    }

    public var effect: String
    public var arguments: [Argument]

    public init(_ effect: String, _ arguments: KeyValuePairs<String, Expr> = [:]) {
        self.effect = effect
        self.arguments = arguments.map { Argument(parameter: $0.key, value: $0.value) }
    }
}

/// One guarded rule for one event. Updates and effect arguments all read the pre-state.
public struct Transition: Codable, Hashable, Sendable {
    public var id: String
    public var event: String
    public var `guard`: Expr
    public var updates: [Update]
    public var effects: [Emit]

    public init(_ id: String, on event: String, when condition: Expr = true,
                set updates: KeyValuePairs<String, Expr> = [:], emit effects: [Emit] = []) {
        self.id = id
        self.event = event
        self.guard = condition
        self.updates = updates.map { Update($0.key, $0.value) }
        self.effects = effects
    }
}

/// The serializable model. It becomes executable only through `Model.init`, which validates it.
public struct ModelSpec: Codable, Hashable, Sendable {
    public var id: String
    public var semantics: String
    public var state: [StateDecl]
    public var events: [EventDecl]
    public var effects: [EffectDecl]
    public var transitions: [Transition]

    public init(id: String, state: [StateDecl], events: [EventDecl], effects: [EffectDecl] = [],
                transitions: [Transition]) {
        self.id = id
        self.semantics = VungIRSemantics.version
        self.state = state
        self.events = events
        self.effects = effects
        self.transitions = transitions
    }
}

public enum ModelIssue: Error, Hashable, Sendable {
    case unsupportedSemantics(String)
    case emptyDomain(String)
    case duplicateID(String)
    case initialOutOfDomain(String)
    case unknownReference(String)
    case illTyped(String)
    case duplicateUpdate(transition: String, field: String)
    case nextOutsidePrePostLaw(String)
    case unboundedEventDomain(String)
}

public enum Trap: Hashable, Sendable, CustomStringConvertible {
    /// More than one rule of the event is enabled in the same state.
    case ambiguous(transitions: [String])
    case evaluation(transition: String, error: EvaluationError)
    /// A computed value lies outside the declared sort of its field or effect parameter.
    case outOfRange(transition: String, target: String)

    public var description: String {
        switch self {
        case .ambiguous(let transitions): "rules \(transitions.joined(separator: ", ")) are enabled together"
        case .evaluation(let transition, let error): "rule \(transition) failed to evaluate (\(error))"
        case .outOfRange(let transition, let target): "rule \(transition) computes a value outside the sort of \(target)"
        }
    }
}

public struct Step: Hashable, Sendable {
    public let transition: String
    public let state: ModelState
    public let effects: [EffectRequest]
}

public enum Outcome: Hashable, Sendable {
    /// Exactly one rule was enabled. The new state and the requested effects are returned together.
    case accepted(Step)
    /// No rule of the event is enabled. Nothing changes and nothing is emitted.
    case blocked
    /// The event or its payload is outside the declared domain. It never reaches a rule.
    case invalidEvent(String)
    /// The model is not defined here. Nothing changes; verification reports it as a violation.
    case trap(Trap)
}

/// A validated guarded-transition model. The runtime and the explorer both call `dispatch`.
public struct Model: Sendable {
    public indirect enum ExprType: Hashable, Sendable {
        case bool, int
        case enumeration([String])
        /// Tag literals not yet tied to one enumeration.
        case tags(Set<String>)
    }

    public let spec: ModelSpec
    public let initial: ModelState
    private let sorts: [String: Sort]
    private let events: [String: EventDecl]
    private let effects: [String: EffectDecl]
    private let rules: [String: [Transition]]

    public init(_ spec: ModelSpec) throws {
        guard spec.semantics == VungIRSemantics.version else { throw ModelIssue.unsupportedSemantics(spec.semantics) }
        guard !spec.state.isEmpty, !spec.events.isEmpty else { throw ModelIssue.emptyDomain(spec.id) }

        func unique(_ ids: [String]) throws {
            var seen: Set<String> = []
            for id in ids where !seen.insert(id).inserted { throw ModelIssue.duplicateID(id) }
        }
        func wellFormed(_ sort: Sort, _ owner: String) throws {
            switch sort {
            case .bool: break
            case .int(let min, let max): guard min <= max else { throw ModelIssue.emptyDomain(owner) }
            case .enumeration(let cases):
                guard !cases.isEmpty else { throw ModelIssue.emptyDomain(owner) }
                try unique(cases)
            }
        }

        try unique(spec.state.map(\.id))
        try unique(spec.events.map(\.id))
        try unique(spec.effects.map(\.id))
        try unique(spec.transitions.map(\.id))
        for field in spec.state {
            try wellFormed(field.sort, field.id)
            guard field.sort.contains(field.initial) else { throw ModelIssue.initialOutOfDomain(field.id) }
        }
        for (owner, parameters) in spec.events.map({ ($0.id, $0.parameters) }) + spec.effects.map({ ($0.id, $0.parameters) }) {
            try unique(parameters.map(\.id))
            for parameter in parameters { try wellFormed(parameter.sort, "\(owner).\(parameter.id)") }
        }

        self.spec = spec
        sorts = Dictionary(uniqueKeysWithValues: spec.state.map { ($0.id, $0.sort) })
        events = Dictionary(uniqueKeysWithValues: spec.events.map { ($0.id, $0) })
        effects = Dictionary(uniqueKeysWithValues: spec.effects.map { ($0.id, $0) })
        rules = Dictionary(grouping: spec.transitions, by: \.event)
        initial = ModelState(Dictionary(uniqueKeysWithValues: spec.state.map { ($0.id, $0.initial) }))

        for rule in spec.transitions {
            guard let event = events[rule.event] else { throw ModelIssue.unknownReference(rule.event) }
            try requireBoolean(rule.guard, parameters: event.parameters, context: "\(rule.id).guard")
            var written: Set<String> = []
            for update in rule.updates {
                guard let sort = sorts[update.target] else { throw ModelIssue.unknownReference(update.target) }
                guard written.insert(update.target).inserted else {
                    throw ModelIssue.duplicateUpdate(transition: rule.id, field: update.target)
                }
                let context = "\(rule.id).\(update.target)"
                guard Self.fits(try type(of: update.value, parameters: event.parameters, allowNext: false, context: context),
                                sort) else { throw ModelIssue.illTyped(context) }
            }
            for emit in rule.effects {
                guard let effect = effects[emit.effect] else { throw ModelIssue.unknownReference(emit.effect) }
                try unique(emit.arguments.map(\.parameter))
                guard Set(emit.arguments.map(\.parameter)) == Set(effect.parameters.map(\.id)) else {
                    throw ModelIssue.illTyped("\(rule.id).\(emit.effect)")
                }
                for argument in emit.arguments {
                    let sort = effect.parameters.first { $0.id == argument.parameter }!.sort
                    let context = "\(rule.id).\(emit.effect).\(argument.parameter)"
                    guard Self.fits(try type(of: argument.value, parameters: event.parameters, allowNext: false,
                                             context: context), sort) else { throw ModelIssue.illTyped(context) }
                }
            }
        }
    }

    public func event(_ id: String) -> EventDecl? { events[id] }

    public func contains(_ state: ModelState) -> Bool {
        state.fields.count == sorts.count && state.fields.allSatisfy { sorts[$0.key]?.contains($0.value) == true }
    }

    /// Every event with every payload in its declared domain, in declaration order.
    public func admissibleEvents(limit: Int = 4_096) throws -> [Event] {
        var result: [Event] = []
        for event in spec.events {
            var payloads: [[String: Value]] = [[:]]
            for parameter in event.parameters {
                guard let values = parameter.sort.values(limit: limit), payloads.count * values.count <= limit else {
                    throw ModelIssue.unboundedEventDomain("\(event.id).\(parameter.id)")
                }
                payloads = payloads.flatMap { payload in
                    values.map { value in payload.merging([parameter.id: value]) { _, new in new } }
                }
            }
            result += payloads.map { Event(event.id, $0) }
        }
        return result
    }

    /// The single step function. It never mutates anything; the caller commits `Step.state`.
    public func dispatch(_ event: Event, in state: ModelState) -> Outcome {
        guard let declaration = events[event.id] else { return .invalidEvent("unknown event \(event.id)") }
        guard event.arguments.count == declaration.parameters.count,
              declaration.parameters.allSatisfy({ parameter in
                  event.arguments[parameter.id].map(parameter.sort.contains) == true
              }) else { return .invalidEvent("payload of \(event.id) is outside its declared domain") }
        guard contains(state) else { return .invalidEvent("state is outside the declared domain") }

        var enabled: [Transition] = []
        for rule in rules[event.id] ?? [] {
            do {
                if try rule.guard.evaluate(state: state, parameters: event.arguments) == .bool(true) { enabled.append(rule) }
            } catch {
                return .trap(.evaluation(transition: rule.id, error: error as? EvaluationError ?? .illTyped))
            }
        }
        guard let rule = enabled.first else { return .blocked }
        guard enabled.count == 1 else { return .trap(.ambiguous(transitions: enabled.map(\.id))) }

        var fields = state.fields
        var requests: [EffectRequest] = []
        do {
            for update in rule.updates {
                let value = try update.value.evaluate(state: state, parameters: event.arguments)
                guard sorts[update.target]!.contains(value) else {
                    return .trap(.outOfRange(transition: rule.id, target: update.target))
                }
                fields[update.target] = value
            }
            for emit in rule.effects {
                let declared = effects[emit.effect]!.parameters
                var arguments: [String: Value] = [:]
                for argument in emit.arguments {
                    let value = try argument.value.evaluate(state: state, parameters: event.arguments)
                    guard declared.first(where: { $0.id == argument.parameter })!.sort.contains(value) else {
                        return .trap(.outOfRange(transition: rule.id, target: "\(emit.effect).\(argument.parameter)"))
                    }
                    arguments[argument.parameter] = value
                }
                requests.append(EffectRequest(emit.effect, arguments))
            }
        } catch {
            return .trap(.evaluation(transition: rule.id, error: error as? EvaluationError ?? .illTyped))
        }
        return .accepted(Step(transition: rule.id, state: ModelState(fields), effects: requests))
    }

    // MARK: Type checking

    public func requireBoolean(_ expression: Expr, parameters: [ParameterDecl] = [], allowNext: Bool = false,
                               context: String) throws {
        guard try type(of: expression, parameters: parameters, allowNext: allowNext, context: context) == .bool else {
            throw ModelIssue.illTyped(context)
        }
    }

    public func type(of expression: Expr, parameters: [ParameterDecl], allowNext: Bool,
                     context: String) throws -> ExprType {
        func check(_ operand: Expr) throws -> ExprType {
            try type(of: operand, parameters: parameters, allowNext: allowNext, context: context)
        }
        func require(_ operand: Expr, _ expected: ExprType) throws {
            guard try check(operand) == expected else { throw ModelIssue.illTyped(context) }
        }
        func field(_ id: String) throws -> ExprType {
            guard let sort = sorts[id] else { throw ModelIssue.unknownReference(id) }
            return Self.type(sort)
        }

        switch expression {
        case .literal(.bool): return .bool
        case .literal(.int): return .int
        case .literal(.tag(let tag)): return .tags([tag])
        case .state(let id): return try field(id)
        case .next(let id):
            guard allowNext else { throw ModelIssue.nextOutsidePrePostLaw(context) }
            return try field(id)
        case .param(let id):
            guard let parameter = parameters.first(where: { $0.id == id }) else { throw ModelIssue.unknownReference(id) }
            return Self.type(parameter.sort)
        case .not(let operand):
            try require(operand, .bool)
            return .bool
        case .and(let operands), .or(let operands):
            for operand in operands { try require(operand, .bool) }
            return .bool
        case .implies(let lhs, let rhs):
            try require(lhs, .bool)
            try require(rhs, .bool)
            return .bool
        case .equal(let lhs, let rhs):
            guard Self.unify(try check(lhs), try check(rhs)) != nil else { throw ModelIssue.illTyped(context) }
            return .bool
        case .less(let lhs, let rhs), .lessOrEqual(let lhs, let rhs):
            try require(lhs, .int)
            try require(rhs, .int)
            return .bool
        case .add(let lhs, let rhs), .subtract(let lhs, let rhs), .multiply(let lhs, let rhs):
            try require(lhs, .int)
            try require(rhs, .int)
            return .int
        case .ifThenElse(let condition, let yes, let no):
            try require(condition, .bool)
            guard let result = Self.unify(try check(yes), try check(no)) else { throw ModelIssue.illTyped(context) }
            return result
        }
    }

    private static func type(_ sort: Sort) -> ExprType {
        switch sort {
        case .bool: .bool
        case .int: .int
        case .enumeration(let cases): .enumeration(cases)
        }
    }

    private static func unify(_ lhs: ExprType, _ rhs: ExprType) -> ExprType? {
        switch (lhs, rhs) {
        case (.bool, .bool): .bool
        case (.int, .int): .int
        case (.enumeration(let a), .enumeration(let b)): a == b ? lhs : nil
        case (.enumeration(let cases), .tags(let tags)), (.tags(let tags), .enumeration(let cases)):
            tags.isSubset(of: cases) ? .enumeration(cases) : nil
        case (.tags(let a), .tags(let b)): .tags(a.union(b))
        default: nil
        }
    }

    private static func fits(_ type: ExprType, _ sort: Sort) -> Bool {
        unify(type, Self.type(sort)) != nil
    }
}
