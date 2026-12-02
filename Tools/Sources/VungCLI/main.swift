import Foundation
import VungExplorer
import VungLean
import VungSMT
import VungVerification
import VungModalExample

struct Report: Encodable {
    let schemaVersion = 1
    let model = "modal-v0"
    let law: String
    let backend: String
    let semantics: String
    let status: GuaranteeStatus
    let scope: String
    let reason: String
    let visitedStates: Int
    let checkedTransitions: Int
    let assumptions: [String]
    let counterexample: [String]?
}

func run() throws -> Int32 {
    let arguments = Array(CommandLine.arguments.dropFirst())
    if arguments == ["--help"] || arguments.isEmpty {
        print("Usage: vung check modal [--backend explorer|lean|z3]\nOnly this starter command is implemented.")
        return 0
    }
    guard arguments == ["check", "modal"] ||
            (arguments.count == 4 && Array(arguments.prefix(3)) == ["check", "modal", "--backend"]) else {
        FileHandle.standardError.write(Data("Unsupported command. Run vung --help.\n".utf8))
        return 2
    }
    let backend = arguments.count == 4 ? arguments[3] : "explorer"
    let report: Report
    if backend == "explorer" {
        let result = try Explorer.check(ModalExample.model(), law: ModalExample.validity)
        report = Report(law: result.lawID, backend: backend, semantics: result.semantics,
                        status: result.status, scope: "state invariant; maxDepth=16; maxStates=10000",
                        reason: result.reason, visitedStates: result.visitedStates,
                        checkedTransitions: result.checkedTransitions,
                        assumptions: ["Closed finite state/action domains", "Sequential atomic steps", "No native UI guarantee"],
                        counterexample: result.counterexample?.map(\.rawValue))
    } else {
        let availability: BackendAvailability
        switch backend {
        case "lean": availability = LeanBackend.availability
        case "z3": availability = Z3Backend.availability
        default:
            FileHandle.standardError.write(Data("Unknown backend: \(backend)\n".utf8))
            return 2
        }
        report = Report(law: ModalExample.validity.id, backend: backend, semantics: "finite-table-v0",
                        status: availability.status, scope: "not executed", reason: availability.reason,
                        visitedStates: 0, checkedTransitions: 0, assumptions: [], counterexample: nil)
    }
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    FileHandle.standardOutput.write(try encoder.encode(report))
    print()
    switch report.status {
    case .exhaustive, .proved: return 0
    case .refuted: return 1
    default: return 2
    }
}

do { exit(try run()) }
catch {
    FileHandle.standardError.write(Data("ERROR: \(error)\n".utf8))
    exit(2)
}
