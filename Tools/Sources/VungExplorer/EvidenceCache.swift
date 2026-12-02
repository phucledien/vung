import Foundation
import VungVerification

public struct EvidenceCache {
    public static let explorerVersion = "finite-reachability-v2"
    public struct Key: Codable, Equatable {
        public let schemaVersion: Int
        public let identity: EvidenceIdentity
        public let semantics: String
        public let backendVersion: String
        public let maxDepth: Int
        public let maxStates: Int

        public init(identity: EvidenceIdentity, semantics: String, maxDepth: Int, maxStates: Int) {
            schemaVersion = 1
            self.identity = identity
            self.semantics = semantics
            backendVersion = EvidenceCache.explorerVersion
            self.maxDepth = maxDepth
            self.maxStates = maxStates
        }
    }

    private struct Entry<Value: Codable>: Codable {
        let key: Key
        let checksum: String
        let value: Value
    }

    public let directory: URL

    public init(directory: URL) { self.directory = directory }

    public func read<Value: Codable>(_ type: Value.Type, key: Key) throws -> Value? {
        let url = try location(for: key)
        guard let bytes = try? Data(contentsOf: url),
              let entry = try? CanonicalIR.decode(Entry<Value>.self, from: bytes),
              entry.key == key, try CanonicalIR.hash(entry.value) == entry.checksum else { return nil }
        return entry.value
    }

    public func write(_ value: some Codable, key: Key) throws {
        let file = try location(for: key)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let entry = Entry(key: key, checksum: try CanonicalIR.hash(value), value: value)
        try CanonicalIR.encode(entry).write(to: file, options: .atomic)
    }

    private func location(for key: Key) throws -> URL {
        directory.appendingPathComponent(try CanonicalIR.hash(key)).appendingPathExtension("json")
    }
}
