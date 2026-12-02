public struct FiniteCertificate: Encodable, Sendable {
    public struct Case: Encodable, Sendable {
        public let state: Int
        public let action: Int
        public let target: Int
        public let lawHolds: Bool

        public init(state: Int, action: Int, target: Int, lawHolds: Bool) {
            self.state = state
            self.action = action
            self.target = target
            self.lawHolds = lawHolds
        }
    }

    public let initial: Int
    public let closure: [Int]
    public let cases: [Case]

    public init(initial: Int, closure: [Int], cases: [Case]) {
        self.initial = initial
        self.closure = closure
        self.cases = cases
    }
}
