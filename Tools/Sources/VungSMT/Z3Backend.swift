import Foundation
import VungVerification

public enum Z3Backend {
    public static var availability: BackendAvailability {
        BackendAvailability(name: "z3", status: .notRun, reason: "Z3 runs on a generated finite certificate or exact real constraints.")
    }

    public static func encode(_ certificate: FiniteCertificate, timeout: Int) -> String {
        let closure = certificate.closure.isEmpty ? "false" : "(or " + certificate.closure.map { "(= s \($0))" }.joined(separator: " ") + ")"
        let violations = certificate.cases.map { row in
            "(and (safe \(row.state)) (or (not (safe \(row.target))) (not \(row.lawHolds))))"
        }
        let failure = (["(not (safe \(certificate.initial)))"] + violations).joined(separator: " ")
        return """
        (set-logic QF_LIA)
        (set-option :timeout \(timeout * 1000))
        (define-fun safe ((s Int)) Bool \(closure))
        (assert (or \(failure)))
        (check-sat)
        (get-info :reason-unknown)
        """
    }

    public static func run(file: URL, timeout: Int) throws -> BackendResult {
        guard let executable = BackendProcess.locate("z3", configuredBy: "VUNG_Z3") else {
            return BackendResult(.unsupported, "Z3 was not found. Set VUNG_Z3 to its absolute path.")
        }
        let version = try BackendProcess.run(executable, arguments: ["--version"], timeout: timeout)
        if version.timedOut { return BackendResult(.timeout, "Z3 version lookup timed out.") }
        guard version.exitCode == 0, version.stdout.hasPrefix("Z3 version ") else {
            return BackendResult(.error, "Z3 version lookup failed.")
        }
        let identifier = version.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        let proof = try BackendProcess.run(executable, arguments: ["-smt2", file.path], timeout: timeout)
        let output = proof.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        if proof.timedOut { return BackendResult(.timeout, "Z3 exceeded its wall-clock budget.", version: identifier, log: output) }
        guard proof.exitCode == 0 else { return BackendResult(.error, "Z3 failed.", version: identifier, log: proof.stdout + proof.stderr) }
        switch output.split(whereSeparator: \.isNewline).first {

        case "unsat": return BackendResult(.proved, "The generated counterexample query is unsatisfiable.",
                                           version: identifier, trustBasis: "smt-solver-trusted", log: output)
        case "sat": return BackendResult(.unknown, "Z3 found a satisfiable query without a validated replay.", version: identifier, log: output)
        case "unknown":
            let timedOut = output.contains("timeout")
            return BackendResult(timedOut ? .timeout : .unknown, "Z3 did not decide the query.",
                                 version: identifier, log: output)
        default: return BackendResult(.error, "Unexpected Z3 output.", version: identifier, log: proof.stdout + proof.stderr)
        }
    }

    public static func linearBounds(timeout: Int) -> String {
        """
        (set-logic QF_NRA)
        (set-option :timeout \(timeout * 1000))
        (declare-const l Real)
        (declare-const u Real)
        (declare-const a Real)
        (declare-const b Real)
        (declare-const p Real)
        (define-fun sample () Real (+ (* (- 1 p) a) (* p b)))
        (assert (and (<= l a) (<= a u) (<= l b) (<= b u) (<= 0 p) (<= p 1)))
        (assert (or (< sample l) (> sample u)))
        (check-sat)
        (get-info :reason-unknown)
        """
    }

    public static func rectangleContainment(timeout: Int) -> String {
        """
        (set-logic QF_NRA)
        (set-option :timeout \(timeout * 1000))
        (declare-const x0 Real) (declare-const x1 Real)
        (declare-const y0 Real) (declare-const y1 Real)
        (declare-const w Real) (declare-const h Real)
        (declare-const W Real) (declare-const H Real)
        (declare-const p Real)
        (define-fun x () Real (+ (* (- 1 p) x0) (* p x1)))
        (define-fun y () Real (+ (* (- 1 p) y0) (* p y1)))
        (assert (and (<= 0 p) (<= p 1) (<= 0 w) (<= 0 h)
                     (<= 0 x0) (<= 0 x1) (<= 0 y0) (<= 0 y1)
                     (<= (+ x0 w) W) (<= (+ x1 w) W) (<= (+ y0 h) H) (<= (+ y1 h) H)))
        (assert (or (< x 0) (< y 0) (> (+ x w) W) (> (+ y h) H)))
        (check-sat)
        (get-info :reason-unknown)
        """
    }
}
