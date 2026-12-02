import Foundation
import VungExplorer
import VungVerification
import VungWorkbenchExample

private struct CheckoutRecoveryReport: Encodable {
    let schemaVersion = 1
    let model: String
    let law: String
    let requirement: String
    let scope = "existential finite paths from all reachable source states"
    let semantics: String
    let provenance = Provenance(method: "finite-reverse-reachability-v1", executed: true)
    let assumptions: [String]
    let identity: EvidenceIdentity
    let maxStates: Int
    let status: GuaranteeStatus
    let reason: String
    let graphClosed: Bool
    let visitedStates: Int
    let checkedTransitions: Int
    let reachableSources: Int?
    let counterexample: [CheckoutAction]?
    let violatingState: CheckoutState?
}

func recoverCheckout(_ arguments: ArraySlice<String>) throws -> Int32 {
    var arguments = arguments
    var limit: Int?
    var file: String?
    while let option = arguments.popFirst() {
        guard let value = arguments.popFirst(), !value.isEmpty, !value.hasPrefix("--") else {
            throw UsageError("Missing value for \(option).")
        }
        switch option {
        case "--model-file" where file == nil:
            file = value
        case "--max-states" where limit == nil:
            guard let count = Int(value), count > 0 else { throw UsageError("State budget must be positive.") }
            limit = count
        default:
            throw UsageError("Invalid or duplicate recovery option: \(option).")
        }
    }

    let suite = try checkout()
    let baseline = try suite.baseline.validated()
    let law = Checkout.recoveryLaw(for: baseline)
    let artifact = try file.map { path in
        try CanonicalIR.decode(type(of: suite.baseline), from: Data(contentsOf: URL(fileURLWithPath: path)))
    } ?? suite.baseline
    try suite.validateDomain(artifact)
    let model = try file == nil ? baseline : artifact.validated()
    let maxStates = limit ?? 10_000
    let result = try Explorer.checkRecovery(model, law: law, maxStates: maxStates)
    let report = CheckoutRecoveryReport(
        model: suite.name, law: law.id, requirement: law.requirement, semantics: artifact.semantics,
        assumptions: suite.assumptions,
        identity: try EvidenceIdentity(model: artifact, law: law, assumptions: suite.assumptions),
        maxStates: maxStates, status: result.status, reason: result.reason, graphClosed: result.graphClosed,
        visitedStates: result.visitedStates, checkedTransitions: result.checkedTransitions,
        reachableSources: result.reachableSources, counterexample: result.counterexample,
        violatingState: result.violatingState
    )
    try printReport(report)
    switch result.status {
    case .exhaustive: return 0
    case .refuted: return 1
    default: return 2
    }
}
