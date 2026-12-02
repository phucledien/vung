public struct RequestSlot: Hashable, Codable, Sendable {
    public struct ID: Hashable, Codable, Sendable {
        public let generation: UInt

        public init(generation: UInt) { self.generation = generation }
    }

    public enum Error: Swift.Error, Equatable {
        case alreadyActive, exhausted, stale
    }

    public private(set) var generation: UInt = 0
    public private(set) var active: ID?

    public init() {}

    public mutating func begin() throws -> ID {
        guard active == nil else { throw Error.alreadyActive }
        let (next, overflow) = generation.addingReportingOverflow(1)
        guard !overflow else { throw Error.exhausted }
        generation = next
        let id = ID(generation: next)
        active = id
        return id
    }

    public mutating func finish(_ id: ID) throws {
        guard id == active else { throw Error.stale }
        active = nil
    }

    public mutating func cancel() {
        active = nil
    }

    private enum CodingKeys: CodingKey { case generation, active }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        generation = try container.decode(UInt.self, forKey: .generation)
        active = try container.decodeIfPresent(ID.self, forKey: .active)
        if let active, generation == 0 || active.generation != generation {
            throw DecodingError.dataCorruptedError(forKey: .active, in: container,
                                                    debugDescription: "Active request must match a positive generation.")
        }
    }
}
