public enum ObligationError: Error, Equatable {
    case duplicate, missingDependency, cycle
}

public struct ObligationGraph: Sendable {
    public struct Obligation: Sendable {
        public let id: String
        public let dependencies: [String]

        public init(_ id: String, dependencies: [String] = []) {
            self.id = id
            self.dependencies = dependencies
        }
    }

    public let ordered: [Obligation]

    public init(_ obligations: [Obligation]) throws {
        var byID: [String: Obligation] = [:]
        for obligation in obligations {
            guard byID.updateValue(obligation, forKey: obligation.id) == nil else { throw ObligationError.duplicate }
        }

        var ordered: [Obligation] = []
        var queued: Set<String> = []
        var visited: Set<String> = []
        func visit(_ id: String) throws {
            guard !visited.contains(id) else { return }
            guard let obligation = byID[id] else { throw ObligationError.missingDependency }
            guard queued.insert(id).inserted else { throw ObligationError.cycle }
            for dependency in obligation.dependencies { try visit(dependency) }
            queued.remove(id)
            visited.insert(id)
            ordered.append(obligation)
        }
        for obligation in obligations { try visit(obligation.id) }
        self.ordered = ordered
    }

    public func affected(by changed: Set<String>) -> [String] {
        var affected = changed
        return ordered.compactMap { obligation in
            guard affected.contains(obligation.id) || obligation.dependencies.contains(where: affected.contains) else {
                return nil
            }
            affected.insert(obligation.id)
            return obligation.id
        }
    }
}
