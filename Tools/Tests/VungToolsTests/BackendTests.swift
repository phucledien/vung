import Foundation
import XCTest
import VungLean
import VungSMT
import VungVerification

final class BackendTests: XCTestCase {
    func testObligationInvalidationIsTransitive() throws {
        let graph = try ObligationGraph([
            .init("panel", dependencies: ["geometry", "motion"]),
            .init("logic"),
            .init("motion", dependencies: ["number"]),
            .init("geometry"), .init("number"),
        ])
        XCTAssertEqual(graph.affected(by: ["number"]), ["number", "motion", "panel"])
        XCTAssertThrowsError(try ObligationGraph([.init("a", dependencies: ["b"])]))
        XCTAssertThrowsError(try ObligationGraph([.init("a", dependencies: ["b"]), .init("b", dependencies: ["a"])]))
    }

    func testBackendProcessStopsAtTheWallClockBudget() throws {
        let result = try BackendProcess.run(URL(fileURLWithPath: "/bin/sleep"), arguments: ["30"], timeout: 1)
        XCTAssertTrue(result.timedOut)
    }

    func testUnreviewedLeanAxiomCannotSatisfyProofGate() throws {
        guard ProcessInfo.processInfo.environment["VUNG_LEAN"] != nil else {
            throw XCTSkip("Set VUNG_LEAN to run the pinned Lean integration fixtures.")
        }
        let result = try withArtifact("""
        axiom fabricated : False
        theorem vungProof : False := fabricated
        #print axioms vungProof
        """, extension: "lean") { try LeanBackend.run(file: $0, timeout: 10) }
        XCTAssertEqual(result.status, .error)
        XCTAssertNil(result.trustBasis)
    }

    func testSatisfiableZ3QueryWithoutReplayDoesNotCountAsProof() throws {
        guard ProcessInfo.processInfo.environment["VUNG_Z3"] != nil else {
            throw XCTSkip("Set VUNG_Z3 to run the Z3 integration fixtures.")
        }
        let bad = FiniteCertificate(initial: 0, closure: [0],
                                    cases: [.init(state: 0, action: 0, target: 1, lawHolds: true)])
        let result = try withArtifact(Z3Backend.encode(bad, timeout: 10), extension: "smt2") {
            try Z3Backend.run(file: $0, timeout: 10)
        }
        XCTAssertEqual(result.status, .unknown)
        XCTAssertNil(result.trustBasis)
    }

    private func withArtifact<Result>(_ source: String, extension suffix: String,
                                      run: (URL) throws -> Result) throws -> Result {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension(suffix)
        try Data(source.utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        return try run(file)
    }
}
