import Foundation
import VungExplorer
import VungIR
import VungLaws
import VungVerification
import VungWorkbenchExample

struct GuardedReport: Encodable {
    let schemaVersion = 1
    let model: String
    let law: String
    let requirement: String
    let backend: String
    let semantics: String
    let status: GuaranteeStatus
    let scope: String
    let reason: String
    let visitedStates: Int
    let acceptedTransitions: Int
    let blockedEvents: Int
    let activations: Int
    let maxDepth: Int
    let maxStates: Int
    let assumptions: [String]
    let identity: EvidenceIdentity
    let counterexample: [Event]?
    let violatingState: ModelState?
    let replayFile: String?

    var exitCode: Int32 {
        switch status {
        case .exhaustive: 0
        case .refuted: 1
        default: 2
        }
    }
}

struct GuardedReplayReport: Encodable {
    let law: String
    let identity: EvidenceIdentity
    let events: [Event]
    let violatingState: ModelState
    let status = GuaranteeStatus.refuted
    let method = "runtime-replay"
}

/// Checks a guarded-v1 suite. Solver backends have no lowering for this semantics yet,
/// so they report UNSUPPORTED instead of borrowing the explorer's result.
func checkGuarded(_ options: CheckOptions, baseline: ModelSpec, laws: [Law]) throws -> Int32 {
    guard !options.changed, !options.audit, options.reportPath == nil else {
        throw UsageError("The guarded-v1 suite supports fresh explorer checks only.")
    }
    let spec = try options.modelFile.map { location in
        try CanonicalIR.decode(ModelSpec.self, from: Data(contentsOf: URL(fileURLWithPath: location)))
    } ?? baseline
    guard spec.id == baseline.id else { throw UsageError("The model file describes \(spec.id), not \(baseline.id).") }
    return try checkGuarded(options, spec: spec, laws: laws)
}

/// Checks any guarded-v1 model against a list of laws, both read from JSON files.
/// Unlike --model-file, the files need not be in canonical form; digests use the canonical re-encoding.
func checkModelFiles(model modelPath: String, laws lawsPath: String, _ options: CheckOptions) throws -> Int32 {
    guard !options.changed, !options.audit, options.reportPath == nil, options.modelFile == nil else {
        throw UsageError("check-model supports --all, --law, --max-depth, --max-states and --replay-dir.")
    }
    let spec = try JSONDecoder().decode(ModelSpec.self, from: Data(contentsOf: URL(fileURLWithPath: modelPath)))
    let laws = try JSONDecoder().decode([Law].self, from: Data(contentsOf: URL(fileURLWithPath: lawsPath)))
    guard !laws.isEmpty, Set(laws.map(\.id)).count == laws.count else {
        throw UsageError("The laws file must hold a nonempty array of laws with unique IDs.")
    }
    return try checkGuarded(options, spec: spec, laws: laws)
}

private func checkGuarded(_ options: CheckOptions, spec: ModelSpec, laws: [Law]) throws -> Int32 {
    let model = try Model(spec)
    let selected = options.lawID.map { id in laws.filter { $0.id == id } } ?? (options.all ? laws : Array(laws.prefix(1)))
    guard !selected.isEmpty else { throw UsageError("Unknown law: \(options.lawID ?? "").") }

    let reports = try selected.map { law -> GuardedReport in
        let identity = try EvidenceIdentity(model: spec, law: law, assumptions: law.assumptions)
        func report(_ status: GuaranteeStatus, _ reason: String, _ result: ModelExploration? = nil,
                    replayFile: String? = nil) -> GuardedReport {
            GuardedReport(model: spec.id, law: law.id, requirement: law.requirement, backend: options.backend,
                          semantics: spec.semantics, status: status, scope: law.scope.rawValue, reason: reason,
                          visitedStates: result?.visitedStates ?? 0, acceptedTransitions: result?.acceptedTransitions ?? 0,
                          blockedEvents: result?.blockedEvents ?? 0, activations: result?.activations ?? 0,
                          maxDepth: options.maxDepth, maxStates: options.maxStates, assumptions: law.assumptions,
                          identity: identity, counterexample: result?.counterexample,
                          violatingState: result?.violatingState, replayFile: replayFile)
        }
        guard options.backend == "explorer" else {
            return report(.unsupported, "The \(options.backend) backend has no lowering for \(spec.semantics) yet.")
        }
        let result = try ModelExplorer.check(model, law: law, maxDepth: options.maxDepth, maxStates: options.maxStates)
        var replayFile: String?
        if result.status == .refuted, let directory = options.replayDirectory {
            let parent = URL(fileURLWithPath: directory, isDirectory: true)
            try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
            let filename = "\(law.id).replay.json"
            let witness = try ModelWitness(model: model, law: law, result: result)
            try (CanonicalIR.encode(witness) + Data([10])).write(to: parent.appendingPathComponent(filename), options: .atomic)
            replayFile = filename
        }
        return report(result.status, result.reason, result, replayFile: replayFile)
    }

    if options.all, options.lawID == nil { try printReport(reports) }
    else { try printReport(reports[0]) }
    if reports.contains(where: { $0.exitCode == 1 }) { return 1 }
    return reports.map(\.exitCode).max() ?? 2
}

func replayGuarded(_ data: Data, laws: [Law]) throws -> Int32 {
    let witness = try CanonicalIR.decode(ModelWitness.self, from: data)
    // The law must be one this build declares; a witness cannot bring its own requirement.
    guard laws.contains(witness.law) else { throw ArtifactError.identityMismatch }
    let state = try witness.replay()
    try printReport(GuardedReplayReport(law: witness.law.id, identity: witness.identity, events: witness.events,
                                        violatingState: state))
    return 0
}
