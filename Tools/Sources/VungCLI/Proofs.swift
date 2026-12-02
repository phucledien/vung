import Foundation
import VungExplorer
import VungLean
import VungSMT
import VungVerification

struct ProofReceipt: Codable {
    let artifact: String
    let artifactHash: String
    let result: BackendResult
    let timeoutSeconds: Int
}

struct PrimitiveReport: Encodable {
    let law: String
    let backend: String
    let assumptions: [String]
    let dependencyHashes: [String]
    let identity: EvidenceIdentity?
    let proof: ProofReceipt?
    let status: GuaranteeStatus
}

func runProof(_ source: String, backend: String, directory: String, identity: EvidenceIdentity,
              timeout: Int) throws -> ProofReceipt {
    let artifactKind = backend == "lean" ? "lean" : "smt2"
    let identityHash = try CanonicalIR.hash(identity)
    let bytes = Data((source + "\n").utf8)
    let encodingHash = CanonicalIR.hashBytes(bytes)
    let path = URL(fileURLWithPath: directory, isDirectory: true)
    try FileManager.default.createDirectory(at: path, withIntermediateDirectories: true)
    let file = path.appendingPathComponent("\(identityHash)-\(encodingHash).\(artifactKind)")
    try bytes.write(to: file, options: .atomic)
    let result = backend == "lean" ? try LeanBackend.run(file: file, timeout: timeout)
                                    : try Z3Backend.run(file: file, timeout: timeout)
    guard try Data(contentsOf: file) == bytes else { throw ArtifactError.identityMismatch }
    return ProofReceipt(artifact: file.path, artifactHash: encodingHash, result: result, timeoutSeconds: timeout)
}

func provePrimitives(_ options: CheckOptions) throws -> Int32 {
    guard options.backend == "z3" || options.backend == "lean" else {
        throw UsageError("Primitive proofs require --backend z3 or --backend lean.")
    }
    let graph = try ObligationGraph([
        .init("motion.linear-bounds"),
        .init("layout.interpolated-containment", dependencies: ["motion.linear-bounds"]),
    ])

    var reports: [String: PrimitiveReport] = [:]
    for obligation in graph.ordered {
        let dependencies = obligation.dependencies.compactMap { reports[$0]?.proof?.artifactHash }
        let assumptions: [String]
        let source: String
        switch (options.backend, obligation.id) {
        case ("lean", "motion.linear-bounds"):
            assumptions = ["Natural-number endpoints between lo and hi", "Natural-number interpolation weights"]
            source = LeanBackend.linearBounds
        case ("z3", "motion.linear-bounds"):
            assumptions = ["Exact real endpoints within the declared bounds", "Exact real progress in [0, 1]"]
            source = Z3Backend.linearBounds(timeout: options.timeout)
        case ("lean", "layout.interpolated-containment"):
            assumptions = ["Natural-number coordinates and dimensions", "Both endpoint rectangles fit inside the viewport",
                           "Natural-number interpolation weights"]
            source = LeanBackend.rectangleContainment
        case ("z3", "layout.interpolated-containment"):
            assumptions = ["Exact real viewport with origin at zero", "Fixed nonnegative panel dimensions",
                           "Both endpoint rectangles fit inside the viewport", "Exact real progress in [0, 1]"]
            source = Z3Backend.rectangleContainment(timeout: options.timeout)
        default:
            reports[obligation.id] = PrimitiveReport(law: obligation.id, backend: options.backend, assumptions: [],
                                                       dependencyHashes: dependencies, identity: nil,
                                                       proof: nil, status: .unsupported)
            continue
        }
        guard obligation.dependencies.allSatisfy({ reports[$0]?.status == .proved }) else {
            reports[obligation.id] = PrimitiveReport(law: obligation.id, backend: options.backend, assumptions: assumptions,
                                                       dependencyHashes: dependencies, identity: nil,
                                                       proof: nil, status: .notRun)
            continue
        }
        let identity = try EvidenceIdentity(model: "exact-weighted-linear-v1", law: source,
                                            assumptions: assumptions + dependencies)
        let proof = try runProof(source, backend: options.backend, directory: options.artifactDirectory,
                                 identity: identity, timeout: options.timeout)
        reports[obligation.id] = PrimitiveReport(law: obligation.id, backend: options.backend, assumptions: assumptions,
                                                   dependencyHashes: dependencies, identity: identity,
                                                   proof: proof, status: proof.result.status)
    }
    let selected = graph.ordered.compactMap { reports[$0.id] }.filter { options.lawID == nil || $0.law == options.lawID }
    guard !selected.isEmpty else { throw UsageError("Unknown primitive law.") }
    try printReport(selected)
    return selected.allSatisfy { $0.status == .proved } ? 0 : 2
}
