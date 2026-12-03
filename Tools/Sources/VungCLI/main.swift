import Foundation
import VungCore
import VungExplorer
import VungIR
import VungLaws
import VungLean
import VungLogic
import VungModalExample
import VungSMT
import VungVerification
import VungWorkbenchExample

struct Suite<S, A, F, B> where S: Hashable & Codable & Sendable, A: Hashable & Codable & Sendable,
                             A: RawRepresentable, A.RawValue == String,
                             F: Hashable & Codable & Sendable, B: Hashable & Codable & Sendable {
    typealias Artifact = ProjectedModel<S, A, F, B>
    typealias Law = FiniteLaw<S, A, F, B>
    typealias Witness = Counterexample<S, A, F, B>
    typealias Result = Report<S, A>

    let name: String
    let baseline: Artifact
    let laws: [Law]
    let assumptions: [String]

    var certificateAssumptions: [String] {
        assumptions + [
            "The Swift interpreter supplies the finite law truth table",
            "The certificate generator represents the same transition relation as the Swift model",
        ]
    }

    func check(_ options: CheckOptions) throws -> Int32 {
        let artifact = try options.modelFile.map { location in
            try CanonicalIR.decode(Artifact.self, from: Data(contentsOf: URL(fileURLWithPath: location)))
        } ?? baseline
        try validateDomain(artifact)
        let model = try artifact.validated()
        let selected = options.lawID.map { id in laws.filter { $0.id == id } } ?? (options.all ? laws : Array(laws.prefix(1)))
        guard !selected.isEmpty else { throw UsageError("Unknown law: \(options.lawID ?? "").") }
        let cache = EvidenceCache(directory: URL(fileURLWithPath: options.cacheDirectory, isDirectory: true))
        let proofAssumptions = options.backend == "explorer" ? assumptions : certificateAssumptions

        var durations: [String: Double] = [:]
        let reports = try selected.map { law -> Result in
            let started = ProcessInfo.processInfo.systemUptime
            defer { durations[law.id] = (ProcessInfo.processInfo.systemUptime - started) * 1_000 }
            let identity = try EvidenceIdentity(model: artifact, law: law, assumptions: proofAssumptions)
            let key = EvidenceCache.Key(identity: identity, semantics: artifact.semantics,
                                        maxDepth: options.maxDepth, maxStates: options.maxStates)
            let prior: Result? = options.changed || options.audit && options.backend == "explorer"
                ? try cache.read(Result.self, key: key) : nil
            if options.changed, var prior, prior.status == .exhaustive, prior.identity == identity {
                prior.cache = "hit"
                return prior
            }
            let result = try Explorer.check(model, projections: artifact.projections, law: law,
                                            maxDepth: options.maxDepth, maxStates: options.maxStates)

            var proof: ProofReceipt?
            if result.status == .exhaustive && options.backend != "explorer" {
                let certificate = try Explorer.certificate(model, projections: artifact.projections, law: law)
                let source = options.backend == "lean" ? LeanBackend.encode(certificate)
                    : Z3Backend.encode(certificate, timeout: options.timeout)
                proof = try runProof(source, backend: options.backend, directory: options.artifactDirectory,
                                     identity: identity, timeout: options.timeout)
            }

            var replayFile: String?
            if result.status == .refuted {
                let witness = try Witness(model: artifact, law: law, assumptions: proofAssumptions, result: result)
                if let directory = options.replayDirectory {
                    let parent = URL(fileURLWithPath: directory, isDirectory: true)
                    try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
                    let filename = "\(law.id).replay.json"
                    let bytes = try CanonicalIR.encode(witness) + Data([10])
                    try bytes.write(to: parent.appendingPathComponent(filename), options: .atomic)
                    replayFile = filename
                }
            }

            let provenance = Provenance(method: proof == nil ? "finite-reachability" : "finite-closure-certificate",
                                        executed: proof?.result.version != nil || proof == nil,
                                        proof: proof?.result, artifact: proof?.artifact, artifactHash: proof?.artifactHash,
                                        timeoutSeconds: proof?.timeoutSeconds)
            var report = Result(model: name, law: law.id, backend: options.backend, semantics: artifact.semantics,
                                status: proof?.result.status ?? result.status, scope: law.scope.rawValue,
                                reason: proof?.result.reason ?? result.reason, visitedStates: result.visitedStates,
                                checkedTransitions: result.checkedTransitions, maxDepth: options.maxDepth,
                                maxStates: options.maxStates, assumptions: proofAssumptions, identity: identity,
                                provenance: provenance, counterexample: result.counterexample,
                                violatingState: result.violatingState, replayFile: replayFile)
            if options.audit {
                if let prior, prior.status != report.status || prior.visitedStates != report.visitedStates ||
                    prior.checkedTransitions != report.checkedTransitions {
                    throw UsageError("Fresh verification disagrees with cached evidence for \(law.id).")
                }
                report.cache = prior == nil ? "fresh" : "confirmed"
            } else if options.changed {
                if report.status == .exhaustive { try cache.write(report, key: key) }
                report.cache = "miss"
            }
            return report
        }

        if let path = options.reportPath {
            try writeInterchangeReport(to: URL(fileURLWithPath: path), model: artifact,
                                       reports: reports, durations: durations)
        }
        if options.all, options.lawID == nil { try printReport(reports) }
        else { try printReport(reports[0]) }
        if reports.contains(where: { $0.exitCode == 1 }) { return 1 }
        return reports.map(\.exitCode).max() ?? 2
    }

    func replay(_ data: Data) throws -> Int32 {
        let witness = try CanonicalIR.decode(Witness.self, from: data)
        try validateDomain(witness.model)
        guard let law = laws.first(where: { $0.id == witness.law.id }),
              try CanonicalIR.hash(law) == witness.identity.lawHash,
              [assumptions, certificateAssumptions].contains(witness.assumptions) else { throw ArtifactError.identityMismatch }
        let state = try witness.replay()
        try printReport(ReplayReport(law: law.id, identity: witness.identity, actions: witness.actions, violatingState: state))
        return 0
    }

    func validateDomain(_ artifact: Artifact) throws {
        guard artifact.states == baseline.states, artifact.actions == baseline.actions, artifact.initial == baseline.initial,
              Set(artifact.projections.scalars.map(\.field)) == Set(baseline.projections.scalars.map(\.field)),
              Set(artifact.projections.booleans.map(\.field)) == Set(baseline.projections.booleans.map(\.field)) else {
            throw UsageError("The model must retain the declared state, action, initial state and field domains.")
        }
    }
}

func modal() throws -> Suite<ModalState, ModalAction, ModalScalarField, ModalBooleanField> {
    try Suite(name: "modal-v0", baseline: .init(ModalExample.model(), projections: ModalExample.projections),
              laws: ModalLaws.all, assumptions: [
                  "Closed finite state and action domains",
                  "Sequential atomic steps and stuttering for unlisted pairs",
                  "Discrete progress samples and finite Swift Double logical-point geometry",
                  "Fixed 320 by 640 model viewport",
              ])
}

func checkout() throws -> Suite<CheckoutState, CheckoutAction, String, String> {
    let model = try Checkout.model()
    let fields = try FiniteProjections<CheckoutState, String, String>(scalars: [], booleans: [])
    return Suite(name: "checkout", baseline: .init(model, projections: fields), laws: Checkout.laws(for: model),
                 assumptions: [
                     "Closed finite cart and action domains with sequential atomic steps",
                     "At most three items and two request attempts per order",
                     "Responses are explicit simulated events and carry their original request generation",
                 ])
}

func run(_ arguments: [String]) throws -> Int32 {
    if arguments == ["--help"] || arguments.isEmpty {
        print("""
        Usage: vung check modal|checkout [--all | --law ID] [--backend explorer|lean|z3]
                         [--max-depth N] [--max-states N] [--timeout SECONDS]
                         [--model-file PATH] [--replay-dir PATH] [--artifact-dir PATH]
                         [--changed | --fresh] [--cache-dir PATH] [--report PATH]
               vung check checkout-guarded [--all | --law ID] [--max-depth N] [--max-states N]
                         [--model-file PATH] [--replay-dir PATH]
               vung check-model MODEL.json LAWS.json [--all | --law ID] [--max-depth N] [--max-states N]
                         [--replay-dir PATH]
               vung export modal|checkout|checkout-guarded
               vung recover checkout [--model-file PATH] [--max-states N]
               vung replay PATH [--laws LAWS.json]
               vung prove primitives --backend lean|z3 [--law ID]
               vung audit modal|checkout [--backend explorer|lean|z3]
               vung benchmark
        """)
        return 0
    }
    if arguments == ["benchmark"] {
        try benchmark()
        return 0
    }
    guard arguments.count >= 2 else { throw UsageError("Unsupported command. Run vung --help.") }
    if arguments[0] == "check-model" {
        guard arguments.count >= 3 else { throw UsageError("Usage: vung check-model MODEL.json LAWS.json [options].") }
        return try checkModelFiles(model: arguments[1], laws: arguments[2], CheckOptions(arguments.dropFirst(3)))
    }
    if arguments[0] == "replay", arguments.count == 4, arguments[2] == "--laws" {
        let laws = try JSONDecoder().decode([Law].self, from: Data(contentsOf: URL(fileURLWithPath: arguments[3])))
        return try replayGuarded(Data(contentsOf: URL(fileURLWithPath: arguments[1])), laws: laws)
    }
    switch (arguments[0], arguments[1]) {
    case ("recover", "checkout"):
        return try recoverCheckout(arguments.dropFirst(2))
    case ("check", "checkout-guarded"):
        return try checkGuarded(CheckOptions(arguments.dropFirst(2)), baseline: GuardedCheckout.spec,
                                laws: GuardedCheckout.laws)
    case ("export", "checkout-guarded") where arguments.count == 2:
        try printCanonical(GuardedCheckout.spec)
    case ("check", "modal"), ("audit", "modal"):
        return try modal().check(CheckOptions(arguments.dropFirst(2), audit: arguments[0] == "audit"))
    case ("check", "checkout"), ("audit", "checkout"):
        return try checkout().check(CheckOptions(arguments.dropFirst(2), audit: arguments[0] == "audit"))
    case ("check", "--changed"):
        let trailing = arguments.dropFirst(2)
        if trailing.first == "checkout" {
            return try checkout().check(CheckOptions((["--changed"] + Array(trailing.dropFirst()))[...]))
        }
        let options = trailing.first == "modal" ? trailing.dropFirst() : trailing
        return try modal().check(CheckOptions((["--changed"] + Array(options))[...]))
    case ("prove", "primitives"), ("audit", "primitives"):
        let options = try CheckOptions(arguments.dropFirst(2))
        guard options.reportPath == nil else { throw UsageError("--report requires a finite model suite.") }
        return try provePrimitives(options)
    case ("export", "modal") where arguments.count == 2:
        try printCanonical(modal().baseline)
    case ("export", "checkout") where arguments.count == 2:
        try printCanonical(checkout().baseline)
    case ("replay", let path) where arguments.count == 2:
        let file = URL(fileURLWithPath: path)
        let data = try Data(contentsOf: file)
        struct Header: Decodable {
            struct Law: Decodable { let id: String }
            let law: Law?
            let modelId: String?
            let semantics: String?
        }
        let header = try JSONDecoder().decode(Header.self, from: data)
        if header.semantics == VungIRSemantics.version {
            return try replayGuarded(data, laws: GuardedCheckout.laws)
        }
        if let modelID = header.modelId {
            switch modelID {
            case "checkout": return try checkout().replayInterchange(data, directory: file.deletingLastPathComponent())
            case "modal-v0": return try modal().replayInterchange(data, directory: file.deletingLastPathComponent())
            default: throw ArtifactError.identityMismatch
            }
        }
        guard let law = header.law else { throw ArtifactError.invalidCounterexample }
        return law.id.hasPrefix("checkout.") ? try checkout().replay(data) : try modal().replay(data)
    default:
        throw UsageError("Unsupported command. Run vung --help.")
    }
    return 0
}

do { exit(try run(Array(CommandLine.arguments.dropFirst()))) }
catch {
    FileHandle.standardError.write(Data("ERROR: \(error)\n".utf8))
    exit(2)
}
