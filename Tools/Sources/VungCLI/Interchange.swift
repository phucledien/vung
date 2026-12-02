import Foundation
import VungExplorer
import VungVerification

/// The v0.1 interchange vocabulary combines a status, an evidence kind and a scope.
private struct SuiteDocument: Encodable {
    let schemaVersion = "0.1"
    let illustrative = false
    let modelId: String
    let modelDigest: String
    let semanticsVersion: String
    let toolchain: [String: String]
    let results: [LawResult]
    let policyMet: Bool

    struct LawResult: Encodable {
        let lawId: String
        let lawDigest: String
        let status: String
        let evidence: String
        let engine: String
        let scope: Scope
        let durationMs: Double
        let message: String
        let trace: String?
    }

    struct Scope: Encodable {
        let kind: String
        let assumptions: [String]
        let complete: Bool
        let reachableStates: Int
        let transitions: Int
        let bounds: [String: Int]
    }
}

private extension Report {
    var interchangeOutcome: (status: String, evidence: String) {
        switch status {
        case .exhaustive: return ("PROVEN", "exhaustive")
        case .proved where provenance.trustBasis == "lean-kernel": return ("PROVEN", "lean-kernel")
        case .proved where provenance.trustBasis == "smt-solver-trusted": return ("PROVEN", "smt-unsat")
        case .refuted: return ("FAILED", "counterexample")
        case .bounded: return ("BOUNDED", "none")
        case .tested: return ("TESTED", "sample")
        case .timeout: return ("TIMEOUT", "none")
        case .unsupported: return ("UNSUPPORTED", "none")
        case .unknown, .notRun, .error, .proved: return ("UNKNOWN", "none")
        }
    }
}

private struct Trace<State: Codable>: Codable {
    var schemaVersion = "0.1"
    var illustrative = false
    let modelId: String
    let modelDigest: String
    let lawId: String
    let lawDigest: String
    let initial: Snapshot
    let steps: [Step]
    let minimality: String

    struct Snapshot: Codable {
        let state: State
    }

    struct Step: Codable {
        let index: Int
        let event: String
        var payload: [String: String] = [:]
        let before: Snapshot
        let after: Snapshot
        var outcome = "accepted"
    }
}

extension Suite {
    func writeInterchangeReport(to file: URL, model: Artifact, reports: [Result], durations: [String: Double]) throws {
        var versions = ["explorer": EvidenceCache.explorerVersion]
        var results: [SuiteDocument.LawResult] = []
        let directory = file.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let modelDigest = try CanonicalIR.hash(model)
        for report in reports.sorted(by: { $0.law < $1.law }) {
            guard let duration = durations[report.law], let law = laws.first(where: { $0.id == report.law }),
                  report.identity.modelHash == modelDigest else { throw ArtifactError.identityMismatch }
            let provenance = report.provenance
            if let version = provenance.version { versions[report.backend] = version }
            let engine = provenance.method == "finite-reachability" ? "explorer" : report.backend
            let outcome = report.interchangeOutcome
            var bounds = ["maxDepth": report.maxDepth, "maxStates": report.maxStates,
                          "declaredStates": model.states.count, "declaredActions": model.actions.count]
            bounds["timeoutSeconds"] = provenance.timeoutSeconds
            let scope = SuiteDocument.Scope(kind: report.status == .bounded ? "bounded" : "finite",
                                            assumptions: report.assumptions.map { text in
                                                "[sha256:\(CanonicalIR.hashBytes(Data(text.utf8)))] \(text)"
                                            },
                                            complete: outcome.status == "PROVEN",
                                            reachableStates: report.visitedStates,
                                            transitions: report.checkedTransitions, bounds: bounds)
            var message = "\(report.status.rawValue) (\(report.scope), \(provenance.method)). \(report.reason)"
            if let basis = provenance.trustBasis { message += " Trust basis: \(basis)." }
            if let hash = provenance.artifactHash { message += " Backend input SHA-256: \(hash)." }
            if let cache = report.cache { message += " Cache: \(cache)." }
            var trace: String?
            if report.status == .refuted {
                guard let actions = report.counterexample, let state = report.violatingState else {
                    throw ArtifactError.invalidCounterexample
                }
                // BFS examines prefixes in event-count order. A smaller state budget
                // can discard a shorter prefix before it reaches the bad edge.
                let minimality = report.maxStates >= model.states.count ? "shortest-accepted-events" : "not-established"
                let witness = try makeTrace(model: model, modelDigest: modelDigest, law: law, actions: actions,
                                            end: state, minimality: minimality)
                let bytes = try CanonicalIR.encode(witness)
                let folder = directory.appendingPathComponent("vung-artifacts", isDirectory: true)
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                try CanonicalIR.encode(model).write(to: folder.appendingPathComponent("\(modelDigest).model.json"), options: .atomic)
                let filename = "\(CanonicalIR.hashBytes(bytes)).trace.json"
                try bytes.write(to: folder.appendingPathComponent(filename), options: .atomic)
                trace = "vung-artifacts/\(filename)"
            }
            results.append(.init(lawId: law.id, lawDigest: report.identity.lawHash, status: outcome.status,
                                 evidence: outcome.evidence, engine: engine, scope: scope, durationMs: duration,
                                 message: message, trace: trace))
        }
        guard results.map(\.lawId) == laws.map(\.id).sorted() else { throw ArtifactError.identityMismatch }
        let document = SuiteDocument(modelId: name, modelDigest: modelDigest, semanticsVersion: model.semantics,
                                     toolchain: versions, results: results, policyMet: results.allSatisfy { $0.status == "PROVEN" })
        try CanonicalIR.encode(document).write(to: file, options: .atomic)
    }

    private func makeTrace(model: Artifact, modelDigest: String, law: Law, actions: [A], end: S,
                           minimality: String) throws -> Trace<S> {
        var steps: [Trace<S>.Step] = []
        _ = try Witness.replay(model: model, law: law, actions: actions, violatingState: end) { before, event, after in
            steps.append(.init(index: steps.count, event: event.rawValue, before: .init(state: before),
                               after: .init(state: after)))
        }
        return try Trace(modelId: name, modelDigest: modelDigest, lawId: law.id, lawDigest: CanonicalIR.hash(law),
                         initial: .init(state: model.initial), steps: steps, minimality: minimality)
    }

    func replayInterchange(_ data: Data, directory: URL) throws -> Int32 {
        let trace = try JSONDecoder().decode(Trace<S>.self, from: data)
        guard trace.schemaVersion == "0.1", !trace.illustrative else { throw ArtifactError.unsupportedSchema }
        guard trace.modelId == name, trace.modelDigest.utf8.count == 64,
              trace.modelDigest.utf8.allSatisfy({ (48...57).contains($0) || (97...102).contains($0) }),
              let law = laws.first(where: { $0.id == trace.lawId }),
              try CanonicalIR.hash(law) == trace.lawDigest else { throw ArtifactError.identityMismatch }
        let file = directory.appendingPathComponent("\(trace.modelDigest).model.json")
        let model = try CanonicalIR.decode(Artifact.self, from: Data(contentsOf: file))
        guard try CanonicalIR.hash(model) == trace.modelDigest else { throw ArtifactError.identityMismatch }
        try validateDomain(model)
        let actions = try trace.steps.map { step in
            guard let event = A(rawValue: step.event) else { throw ArtifactError.invalidCounterexample }
            return event
        }
        let end = trace.steps.last?.after.state ?? trace.initial.state
        switch trace.minimality {
        case "shortest-accepted-events":
            let first = try Explorer.check(model.validated(), projections: model.projections, law: law,
                                           maxDepth: actions.count, maxStates: model.states.count)
            guard first.counterexample?.count == actions.count else { throw ArtifactError.invalidCounterexample }
        case "not-established": break
        default: throw ArtifactError.invalidCounterexample
        }
        let expected = try makeTrace(model: model, modelDigest: trace.modelDigest, law: law, actions: actions,
                                     end: end, minimality: trace.minimality)
        // Compare full JSON to reject unsupported payloads, timestamps, effects or snapshot fields
        // that a typed decoder would otherwise silently discard. Formatting is immaterial.
        func normalized(_ bytes: Data) throws -> Data {
            try JSONSerialization.data(withJSONObject: JSONSerialization.jsonObject(with: bytes), options: [.sortedKeys])
        }
        guard try normalized(data) == normalized(CanonicalIR.encode(expected)) else { throw ArtifactError.invalidCounterexample }
        try printReport(InterchangeReplay(law: law.id, modelDigest: trace.modelDigest, lawDigest: trace.lawDigest,
                                          actions: actions, violatingState: end))
        return 0
    }
}

private struct InterchangeReplay<S: Encodable, A: Encodable>: Encodable {
    let law: String
    let modelDigest: String
    let lawDigest: String
    let actions: [A]
    let violatingState: S
    let status = GuaranteeStatus.refuted
    let provenance = Provenance(method: "runtime-replay", executed: true)
}
