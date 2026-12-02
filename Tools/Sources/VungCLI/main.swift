import Foundation
import VungCore
import VungExplorer
import VungLean
import VungSMT
import VungVerification
import VungModalExample

typealias ModalIR = ProjectedModel<ModalState, ModalAction, ModalScalarField, ModalBooleanField>
typealias ModalReplay = Counterexample<ModalState, ModalAction, ModalScalarField, ModalBooleanField>

let assumptions = [
    "Closed finite state and action domains",
    "Sequential atomic steps and stuttering for unlisted pairs",
    "Discrete progress samples and finite Swift Double logical-point geometry",
    "Fixed 320 by 640 model viewport",
]

struct Provenance: Encodable {
    let method: String
    let executed: Bool
}

struct Report: Encodable {
    let schemaVersion = 2
    let model = "modal-v0"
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
    let counterexample: [ModalAction]?
    let violatingState: ModalState?
    let replayFile: String?

    var exitCode: Int32 {
        switch status {
        case .exhaustive, .proved: 0
        case .refuted: 1
        default: 2
        }
    }
}

struct ReplayReport: Encodable {
    let law: String
    let identity: EvidenceIdentity
    let actions: [ModalAction]
    let violatingState: ModalState
    let status = GuaranteeStatus.refuted
    let provenance = Provenance(method: "runtime-replay", executed: true)
}

struct UsageError: Error, CustomStringConvertible {
    let description: String
    init(_ description: String) { self.description = description }
}

struct CheckOptions {
    let laws: [ModalLaw]
    let all: Bool
    let backend: String
    let maxDepth: Int
    let maxStates: Int
    let modelFile: String?
    let replayDirectory: String?

    init(_ arguments: ArraySlice<String>) throws {
        var arguments = arguments
        var options: [String: String] = [:]
        var all = false
        while let option = arguments.popFirst() {
            if option == "--all", !all {
                all = true
                continue
            }
            guard ["--law", "--backend", "--max-depth", "--max-states", "--model-file", "--replay-dir"].contains(option),
                  options[option] == nil, let value = arguments.popFirst(),
                  !value.isEmpty, !value.hasPrefix("--") else {
                throw UsageError("Invalid or duplicate option: \(option). Run vung --help.")
            }
            options[option] = value
        }
        guard !all || options["--law"] == nil else {
            throw UsageError("Choose either --all or --law.")
        }
        if all {
            laws = ModalLaws.all
        } else {
            let lawID = options["--law"] ?? ModalLaws.validity.id
            guard let law = ModalLaws.all.first(where: { $0.id == lawID }) else {
                throw UsageError("Unknown law: \(lawID).")
            }
            laws = [law]
        }
        self.all = all
        backend = options["--backend"] ?? "explorer"
        guard ["explorer", "lean", "z3"].contains(backend) else {
            throw UsageError("Unknown backend: \(backend).")
        }
        guard let depth = Int(options["--max-depth"] ?? "16"), depth >= 0,
              let states = Int(options["--max-states"] ?? "10000"), states > 0 else {
            throw UsageError("Depth must be nonnegative and the state budget positive.")
        }
        maxDepth = depth
        maxStates = states
        modelFile = options["--model-file"]
        replayDirectory = options["--replay-dir"]
    }
}

func modalIR() throws -> ModalIR {
    try ModalIR(ModalExample.model(), projections: ModalExample.projections)
}

func validateModalDomain(_ model: ModalIR) throws {
    let fields = ModalExample.projections
    guard model.states == ModalState.allCases, model.actions == ModalAction.allCases,
          model.initial == .hidden,
          Set(model.projections.scalars.map(\.field)) == Set(fields.scalars.map(\.field)),
          Set(model.projections.booleans.map(\.field)) == Set(fields.booleans.map(\.field)) else {
        throw UsageError("The model must retain the modal state, action, initial state and field domains.")
    }
}

func printReport(_ report: some Encodable) throws {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    FileHandle.standardOutput.write(try encoder.encode(report) + Data([10]))
}

func check(_ options: CheckOptions) throws -> Int32 {
    let artifact: ModalIR
    if let modelFile = options.modelFile {
        artifact = try CanonicalIR.decode(ModalIR.self, from: Data(contentsOf: URL(fileURLWithPath: modelFile)))
    } else {
        artifact = try modalIR()
    }
    try validateModalDomain(artifact)
    let model = try artifact.validated()
    let reports = try options.laws.map { law -> Report in
        let identity = try EvidenceIdentity(model: artifact, law: law, assumptions: assumptions)
        let availability = options.backend == "lean" ? LeanBackend.availability : Z3Backend.availability
        let result = options.backend == "explorer" ? try Explorer.check(
            model, projections: artifact.projections, law: law,
            maxDepth: options.maxDepth, maxStates: options.maxStates
        ) : nil
        var replayFile: String?
        if let directory = options.replayDirectory, let result, result.status == .refuted {
            let replay = try ModalReplay(model: artifact, law: law, assumptions: assumptions, result: result)
            let parent = URL(fileURLWithPath: directory, isDirectory: true)
            try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
            let filename = "\(law.id).replay.json"
            try (CanonicalIR.encode(replay) + Data([10])).write(to: parent.appendingPathComponent(filename), options: .atomic)
            replayFile = filename
        }
        return Report(law: law.id, backend: options.backend, semantics: artifact.semantics,
                      status: result?.status ?? availability.status, scope: law.scope.rawValue,
                      reason: result?.reason ?? availability.reason, visitedStates: result?.visitedStates ?? 0,
                      checkedTransitions: result?.checkedTransitions ?? 0, maxDepth: options.maxDepth,
                      maxStates: options.maxStates, assumptions: assumptions, identity: identity,
                      provenance: Provenance(method: result == nil ? "capability" : "finite-reachability",
                                             executed: result != nil),
                      counterexample: result?.counterexample, violatingState: result?.violatingState,
                      replayFile: replayFile)
    }
    if options.all {
        try printReport(reports)
    } else {
        try printReport(reports[0])
    }
    if reports.contains(where: { $0.exitCode == 1 }) { return 1 }
    return reports.map(\.exitCode).max() ?? 2
}

func run(_ arguments: [String]) throws -> Int32 {
    if arguments == ["--help"] || arguments.isEmpty {
        print("""
        Usage: vung check modal [--all | --law ID] [--backend explorer|lean|z3]
                                [--max-depth N] [--max-states N] [--model-file PATH] [--replay-dir PATH]
               vung export modal
               vung replay PATH
        """)
        return 0
    }
    if arguments.starts(with: ["check", "modal"]) {
        return try check(CheckOptions(arguments.dropFirst(2)))
    }
    if arguments == ["export", "modal"] {
        let model = try modalIR()
        _ = try model.validated()
        FileHandle.standardOutput.write(try CanonicalIR.encode(model) + Data([10]))
        return 0
    }
    if arguments.count == 2, arguments.first == "replay" {
        let data = try Data(contentsOf: URL(fileURLWithPath: arguments[1]))
        let replay = try CanonicalIR.decode(ModalReplay.self, from: data)
        try validateModalDomain(replay.model)
        guard let law = ModalLaws.all.first(where: { $0.id == replay.law.id }),
              try CanonicalIR.hash(law) == replay.identity.lawHash, replay.assumptions == assumptions else {
            throw ArtifactError.identityMismatch
        }
        let state = try replay.replay()
        try printReport(ReplayReport(law: law.id, identity: replay.identity, actions: replay.actions, violatingState: state))
        return 0
    }
    throw UsageError("Unsupported command. Run vung --help.")
}

do { exit(try run(Array(CommandLine.arguments.dropFirst()))) }
catch {
    FileHandle.standardError.write(Data("ERROR: \(error)\n".utf8))
    exit(2)
}
