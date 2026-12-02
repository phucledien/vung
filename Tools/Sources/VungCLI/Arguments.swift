struct UsageError: Error, CustomStringConvertible {
    let description: String
    init(_ description: String) { self.description = description }
}

struct CheckOptions {
    let all: Bool
    let lawID: String?
    let backend: String
    let maxDepth: Int
    let maxStates: Int
    let modelFile: String?
    let replayDirectory: String?
    let reportPath: String?
    let artifactDirectory: String
    let timeout: Int
    let changed: Bool
    let audit: Bool
    let cacheDirectory: String

    enum Default {
        static let artifacts = ".vung-cache/artifacts"
        static let results = ".vung-cache/results"
    }

    init(_ arguments: ArraySlice<String>, audit: Bool = false) throws {
        var arguments = arguments
        var options: [String: String] = [:]
        var flags: Set<String> = []
        while let option = arguments.popFirst() {
            if ["--all", "--changed", "--fresh"].contains(option) {
                guard flags.insert(option).inserted else { throw UsageError("Duplicate option: \(option).") }
                continue
            }
            guard ["--law", "--backend", "--max-depth", "--max-states", "--model-file", "--replay-dir",
                   "--artifact-dir", "--timeout", "--cache-dir", "--report"].contains(option),
                  options[option] == nil, let value = arguments.popFirst(),
                  !value.isEmpty, !value.hasPrefix("--") else {
                throw UsageError("Invalid or duplicate option: \(option). Run vung --help.")
            }
            options[option] = value
        }
        reportPath = options["--report"]
        all = flags.contains("--all") || audit || reportPath != nil
        lawID = options["--law"]
        guard reportPath == nil || lawID == nil else {
            throw UsageError("--report evaluates the entire suite. Remove --law to write a suite report.")
        }
        guard !flags.contains("--all") || lawID == nil else {
            throw UsageError("Choose either --all or --law.")
        }
        guard !flags.contains("--changed") || !flags.contains("--fresh") && !audit else {
            throw UsageError("Choose a fresh check, audit, or incremental check.")
        }
        self.audit = audit
        changed = flags.contains("--changed")
        backend = options["--backend"] ?? "explorer"
        guard ["explorer", "lean", "z3"].contains(backend) else {
            throw UsageError("Unknown backend: \(backend).")
        }
        guard !changed || backend == "explorer" else {
            throw UsageError("Incremental reuse is available for the finite explorer.")
        }
        guard let depth = Int(options["--max-depth"] ?? "32"), depth >= 0,
              let states = Int(options["--max-states"] ?? "10000"), states > 0,
              let timeout = Int(options["--timeout"] ?? "10"), (1...300).contains(timeout) else {
            throw UsageError("Depth must be nonnegative, state budget positive, and timeout 1 to 300 seconds.")
        }
        maxDepth = depth
        maxStates = states
        self.timeout = timeout
        modelFile = options["--model-file"]
        replayDirectory = options["--replay-dir"]
        artifactDirectory = options["--artifact-dir"] ?? Default.artifacts
        cacheDirectory = options["--cache-dir"] ?? Default.results
    }
}
