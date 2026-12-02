/// Evidence categories, not an ordered scale and never a generic PASS.
public enum GuaranteeStatus: String, Codable, Sendable {
    case proved = "PROVED"
    case exhaustive = "EXHAUSTIVE"
    case bounded = "BOUNDED"
    case tested = "TESTED"
    case refuted = "REFUTED"
    case unknown = "UNKNOWN"
    case timeout = "TIMEOUT"
    case unsupported = "UNSUPPORTED"
    case error = "ERROR"
    case notRun = "NOT_RUN"
}

public struct BackendAvailability: Sendable {
    public let name: String
    public let status: GuaranteeStatus
    public let reason: String
    public init(name: String, status: GuaranteeStatus, reason: String) {
        self.name = name; self.status = status; self.reason = reason
    }
}
