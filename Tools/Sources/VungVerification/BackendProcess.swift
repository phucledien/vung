import Dispatch
import Foundation
#if canImport(Darwin)
import Darwin
#else
import Glibc
#endif

public enum BackendProcess {
    public struct Result: Sendable {
        public let exitCode: Int32
        public let timedOut: Bool
        public let stdout: String
        public let stderr: String
    }

    public static func locate(_ name: String, configuredBy variable: String) -> URL? {
        let environment = ProcessInfo.processInfo.environment
        if let configured = environment[variable] {
            guard configured.hasPrefix("/"), FileManager.default.isExecutableFile(atPath: configured) else { return nil }
            return URL(fileURLWithPath: configured)
        }
        let paths = environment["PATH"]?.split(separator: ":") ?? []
        return paths.filter { $0.hasPrefix("/") }.lazy
            .map { URL(fileURLWithPath: String($0), isDirectory: true).appendingPathComponent(name) }
            .first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }

    public static func run(_ executable: URL, arguments: [String], timeout: Int) throws -> Result {
        let fileManager = FileManager.default
        let directory = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? fileManager.removeItem(at: directory) }
        let outputURL = directory.appendingPathComponent("stdout")
        let errorURL = directory.appendingPathComponent("stderr")
        try Data().write(to: outputURL)
        try Data().write(to: errorURL)
        let output = try FileHandle(forWritingTo: outputURL)
        let error = try FileHandle(forWritingTo: errorURL)
        defer { try? output.close(); try? error.close() }

        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = output
        process.standardError = error
        process.currentDirectoryURL = directory
        let finished = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in finished.signal() }
        try process.run()
        let timedOut = finished.wait(timeout: .now() + .seconds(timeout)) == .timedOut
        if timedOut {
            process.terminate()
            if finished.wait(timeout: .now() + .milliseconds(250)) == .timedOut {
                kill(process.processIdentifier, SIGKILL)
                process.waitUntilExit()
            }
        }
        func read(_ file: URL) throws -> String {
            let handle = try FileHandle(forReadingFrom: file)
            defer { try? handle.close() }
            return String(decoding: try handle.read(upToCount: 256_000) ?? Data(), as: UTF8.self)
        }
        return try Result(exitCode: process.terminationStatus, timedOut: timedOut,
                          stdout: read(outputURL), stderr: read(errorURL))
    }
}

public struct BackendResult: Codable, Sendable {
    public let status: GuaranteeStatus
    public let reason: String
    public let version: String?
    public let trustBasis: String?
    public let log: String?

    public init(_ status: GuaranteeStatus, _ reason: String, version: String? = nil,
                trustBasis: String? = nil, log: String? = nil) {
        self.status = status
        self.reason = reason
        self.version = version
        self.trustBasis = trustBasis
        self.log = log
    }
}
