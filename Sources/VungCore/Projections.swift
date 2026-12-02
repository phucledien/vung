public struct FiniteProjections<
    State: Hashable & Codable & Sendable,
    ScalarField: Hashable & Codable & Sendable,
    BooleanField: Hashable & Codable & Sendable
>: Codable, Sendable {
    public enum Inputs: ExpressionInputs {
        public typealias Scalar = ScalarField
        public typealias Boolean = State
    }

    public typealias Scalar = Expressions<Inputs>.Scalar
    public typealias Boolean = Expressions<Inputs>.Boolean

    public struct ScalarBinding: Codable, Sendable {
        public let field: ScalarField
        public let expression: Scalar

        public init(_ field: ScalarField, _ expression: Scalar) {
            self.field = field
            self.expression = expression
        }
    }

    public struct BooleanBinding: Codable, Sendable {
        public let field: BooleanField
        public let expression: Boolean

        public init(_ field: BooleanField, _ expression: Boolean) {
            self.field = field
            self.expression = expression
        }
    }

    public struct Observation: Sendable {
        fileprivate let scalars: [ScalarField: Double]
        fileprivate let booleans: [BooleanField: Bool]

        public func scalar(_ field: ScalarField) throws -> Double {
            guard let value = scalars[field] else { throw ExpressionError.missingProjection }
            return value
        }

        public func boolean(_ field: BooleanField) throws -> Bool {
            guard let value = booleans[field] else { throw ExpressionError.missingProjection }
            return value
        }
    }

    public let scalars: [ScalarBinding]
    public let booleans: [BooleanBinding]

    public init(scalars: [ScalarBinding], booleans: [BooleanBinding]) throws {
        var available: Set<ScalarField> = []
        func checkRead(_ field: ScalarField) throws {
            guard available.contains(field) else { throw ExpressionError.invalidProjectionBindings }
        }

        for binding in scalars {
            try binding.expression.validate(scalar: checkRead)
            guard available.insert(binding.field).inserted else {
                throw ExpressionError.invalidProjectionBindings
            }
        }
        guard Set(booleans.map(\.field)).count == booleans.count else {
            throw ExpressionError.invalidProjectionBindings
        }
        for binding in booleans { try binding.expression.validate(scalar: checkRead) }
        self.scalars = scalars
        self.booleans = booleans
    }

    private enum CodingKeys: CodingKey { case scalars, booleans }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(scalars: container.decode([ScalarBinding].self, forKey: .scalars),
                      booleans: container.decode([BooleanBinding].self, forKey: .booleans))
    }

    public func validate(states: [State]) throws {
        let domain = Set(states)
        func checkState(_ state: State) throws {
            guard domain.contains(state) else { throw ModelError.unknownState }
        }
        for binding in scalars {
            try binding.expression.validate(scalar: { _ in }, boolean: checkState)
        }
        for binding in booleans {
            try binding.expression.validate(scalar: { _ in }, boolean: checkState)
        }
        for state in states { _ = try observe(state) }
    }

    public func observe(_ state: State) throws -> Observation {
        var scalarValues: [ScalarField: Double] = [:]
        var booleanValues: [BooleanField: Bool] = [:]
        func scalar(_ field: ScalarField) throws -> Double {
            guard let value = scalarValues[field] else { throw ExpressionError.missingProjection }
            return value
        }

        for binding in scalars {
            let value = try binding.expression.evaluate(scalar: scalar, boolean: { $0 == state })
            scalarValues[binding.field] = value
        }
        for binding in booleans {
            booleanValues[binding.field] = try binding.expression.holds(scalar: scalar, boolean: { $0 == state })
        }
        return Observation(scalars: scalarValues, booleans: booleanValues)
    }
}
