/// Every reachable member of `sources` must have a finite path to a member
/// of `destinations`. A source already at a destination has a zero-step path.
/// Keep both arrays in model domain order for reproducible evidence identities.
public struct FiniteRecoveryLaw<State: Hashable & Codable & Sendable>: Codable, Sendable {
    public let id: String
    public let requirement: String
    public let sources: [State]
    public let destinations: [State]

    public init(id: String, requirement: String, sources: [State], destinations: [State]) {
        self.id = id
        self.requirement = requirement
        self.sources = sources
        self.destinations = destinations
    }
}
