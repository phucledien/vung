/// Zero or one selected destination; intentionally not a navigation-stack engine.
public struct ExclusiveRoute<Destination: Hashable & Sendable>: Equatable, Sendable {
    public let destination: Destination?
    public init(_ destination: Destination? = nil) { self.destination = destination }
}
