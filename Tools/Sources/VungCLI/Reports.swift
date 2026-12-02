import Foundation
import VungExplorer
import VungVerification

struct Provenance: Codable {
    let method: String
    let executed: Bool
    let version: String?
    let trustBasis: String?
    let artifact: String?
    let artifactHash: String?
    let timeoutSeconds: Int?
    let log: String?

    init(method: String, executed: Bool, proof: BackendResult? = nil,
         artifact: String? = nil, artifactHash: String? = nil, timeoutSeconds: Int? = nil) {
        self.method = method
        self.executed = executed
        version = proof?.version
        trustBasis = proof?.trustBasis
        self.artifact = artifact
        self.artifactHash = artifactHash
        self.timeoutSeconds = timeoutSeconds
        log = proof?.log
    }
}

struct Report<State: Codable, Action: Codable>: Codable {
    var schemaVersion = 3
    let model: String
    let law: String
    let backend: String
    let semantics: String
    let status: GuaranteeStatus
    let scope: String
    let reason: String
    let visitedStates: Int
    let checkedTransitions: Int
    let maxDepth: Int
    let maxStates: Int
    let assumptions: [String]
    let identity: EvidenceIdentity
    let provenance: Provenance
    var cache: String?
    let counterexample: [Action]?
    let violatingState: State?
    let replayFile: String?

    var exitCode: Int32 {
        switch status {
        case .exhaustive, .proved: 0
        case .refuted: 1
        default: 2
        }
    }
}

struct ReplayReport<State: Encodable, Action: Encodable>: Encodable {
    let law: String
    let identity: EvidenceIdentity
    let actions: [Action]
    let violatingState: State
    let status = GuaranteeStatus.refuted
    let provenance = Provenance(method: "runtime-replay", executed: true)
}

func printReport(_ report: some Encodable) throws {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    FileHandle.standardOutput.write(try encoder.encode(report) + Data([10]))
}

func printCanonical(_ artifact: some Encodable) throws {
    FileHandle.standardOutput.write(try CanonicalIR.encode(artifact) + Data([10]))
}
