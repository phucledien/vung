import Foundation
import VungExplorer
import VungModalExample
import VungVerification

private struct Benchmark: Encodable {
    let obligations: Int
    let coldMilliseconds: Double
    let warmMilliseconds: Double
    let freshMilliseconds: Double
}

func benchmark() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: directory) }
    let suite = try modal()
    let table = try suite.baseline.validated()
    let baseline = ModalLaws.validity

    func milliseconds(_ operation: () throws -> Void) rethrows -> Double {
        let started = ProcessInfo.processInfo.systemUptime
        try operation()
        return (ProcessInfo.processInfo.systemUptime - started) * 1_000
    }

    let runs = try [10, 100, 1_000].map { count in
        let cache = EvidenceCache(directory: directory.appendingPathComponent(String(count), isDirectory: true))
        let items = try (0..<count).map { index in
            let law = ModalLaw(id: "benchmark.\(index)", requirement: baseline.requirement,
                               scope: baseline.scope, predicate: baseline.predicate)
            let identity = try EvidenceIdentity(model: suite.baseline, law: law, assumptions: suite.assumptions)
            return (law, EvidenceCache.Key(identity: identity, semantics: suite.baseline.semantics,
                                           maxDepth: 32, maxStates: 10_000))
        }
        let cold = try milliseconds {
            for (law, key) in items {
                let status = try Explorer.check(table, projections: suite.baseline.projections, law: law, maxDepth: 32).status
                guard status == .exhaustive else { throw UsageError("Synthetic law did not close.") }
                try cache.write(status, key: key)
            }
        }
        let warm = try milliseconds {
            for (_, key) in items {
                guard try cache.read(GuaranteeStatus.self, key: key) == .exhaustive else {
                    throw UsageError("Expected synthetic cache hit.")
                }
            }
        }
        let fresh = try milliseconds {
            for (law, _) in items {
                guard try Explorer.check(table, projections: suite.baseline.projections, law: law, maxDepth: 32).status == .exhaustive else {
                    throw UsageError("Fresh synthetic result did not match.")
                }
            }
        }
        return Benchmark(obligations: count, coldMilliseconds: cold, warmMilliseconds: warm, freshMilliseconds: fresh)
    }
    try printReport(runs)
}
