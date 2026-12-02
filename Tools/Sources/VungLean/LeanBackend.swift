import Foundation
import VungVerification

public enum LeanBackend {
    public static let supportedVersion = "4.19.0"

    public static var availability: BackendAvailability {
        BackendAvailability(name: "lean", status: .notRun, reason: "Lean runs on generated finite certificates and exact primitive theorems.")
    }

    public static func encode(_ certificate: FiniteCertificate) -> String {
        let reachable = certificate.closure.map(String.init).joined(separator: ", ")
        let membership = certificate.closure.elementsEqual(0..<certificate.closure.count)
            ? "decide (s < \(certificate.closure.count))"
            : "([\(reachable)] : List Nat).contains s"
        let rows = certificate.cases.map { "(\($0.state), \($0.action), \($0.target), \($0.lawHolds))" }
        let chunkSize = 64
        let chunks = stride(from: 0, to: rows.count, by: chunkSize).enumerated().map { index, offset in
            let content = rows[offset..<min(offset + chunkSize, rows.count)].joined(separator: ", ")
            return """
            def chunk\(index) : List Row := [\(content)]
            theorem chunk\(index)Checked : chunk\(index).all preserves = true := by decide
            """
        }
        let concatenated = chunks.indices.reversed().reduce("[]") { rest, index in "(chunk\(index) ++ \(rest))" }
        let checked = chunks.indices.reversed().reduce("(rfl : ([] : List Row).all preserves = true)") { rest, index in
            "(allAppend preserves chunk\(index) _ chunk\(index)Checked \(rest))"
        }
        return """
        abbrev Row := Nat × Nat × Nat × Bool
        def safe (s : Nat) : Bool := \(membership)
        def preserves (row : Row) : Bool :=
          !(safe row.1) || (safe row.2.2.1 && row.2.2.2)

        theorem splitAnd : {left right : Bool} → (left && right) = true → left = true ∧ right = true
          | true, true, _ => ⟨rfl, rfl⟩
          | true, false, impossible => nomatch impossible
          | false, _, impossible => nomatch impossible

        theorem allAppend (p : Row → Bool) (left right : List Row)
            (leftOk : left.all p = true) (rightOk : right.all p = true) :
            (left ++ right).all p = true := by
          induction left with
          | nil => exact rightOk
          | cons head rest earlier =>
            change (p head && rest.all p) = true at leftOk
            change (p head && (rest ++ right).all p) = true
            have both := splitAnd leftOk
            exact (congrArg (fun b => b && (rest ++ right).all p) both.1).trans (earlier both.2)

        \(chunks.joined(separator: "\n\n"))

        def cases : List Row := \(concatenated)
        theorem checkedInitial : safe \(certificate.initial) = true := by decide
        set_option maxRecDepth 4096 in
        theorem checkedCases : cases.all preserves = true := \(checked)

        theorem allMembers (p : Row → Bool) {row : Row} {rows : List Row}
            (member : row ∈ rows) : rows.all p = true → p row = true := by
          induction member with
          | head tail =>
            intro all
            change (p row && tail.all p) = true at all
            exact (splitAnd all).1
          | tail head inside earlier =>
            intro all
            change (p head && _) = true at all
            exact earlier (splitAnd all).2

        theorem checkedStep {s a t : Nat} {ok : Bool} (inSafe : safe s = true)
            (step : (s, a, t, ok) ∈ cases) : safe t = true ∧ ok = true := by
          have row := allMembers preserves step checkedCases
          change (!(safe s) || (safe t && ok)) = true at row
          rw [inSafe] at row
          exact splitAnd row

        inductive Reachable : Nat → Prop where
          | initial : Reachable \(certificate.initial)
          | next {s a t : Nat} {ok : Bool} : Reachable s → (s, a, t, ok) ∈ cases → Reachable t

        theorem reachableInClosure {s : Nat} (reach : Reachable s) : safe s = true := by
          induction reach with
          | initial => exact checkedInitial
          | next _ edge earlier => exact (checkedStep earlier edge).1

        theorem vungProof {s a t : Nat} {ok : Bool} (reach : Reachable s)
            (step : (s, a, t, ok) ∈ cases) : ok = true :=
          (checkedStep (reachableInClosure reach) step).2
        #print axioms vungProof
        """
    }

    public static func run(file: URL, timeout: Int) throws -> BackendResult {
        guard let executable = BackendProcess.locate("lean", configuredBy: "VUNG_LEAN") else {
            return BackendResult(.unsupported, "Lean was not found. Set VUNG_LEAN to the absolute path of Lean \(supportedVersion).")
        }
        let version = try BackendProcess.run(executable, arguments: ["--version"], timeout: timeout)
        if version.timedOut { return BackendResult(.timeout, "Lean version lookup timed out.") }
        guard version.exitCode == 0, version.stdout.hasPrefix("Lean (version \(supportedVersion),") else {
            return BackendResult(.unsupported, "Expected Lean \(supportedVersion).", log: version.stdout + version.stderr)
        }
        let identifier = version.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        let proof = try BackendProcess.run(executable, arguments: [file.path], timeout: timeout)
        let output = proof.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        if proof.timedOut { return BackendResult(.timeout, "Lean exceeded its wall-clock budget.", version: identifier, log: output) }
        guard proof.exitCode == 0, output == "'vungProof' does not depend on any axioms", proof.stderr.isEmpty else {
            return BackendResult(.error, "Lean rejected the theorem or the axiom audit.", version: identifier,
                                 log: proof.stdout + proof.stderr)
        }
        return BackendResult(.proved, "The Lean kernel checked the theorem and it has no axiom dependencies.",
                             version: identifier, trustBasis: "lean-kernel", log: output)
    }

    private static let weightedBounds = """
    theorem weightedBounds (lo hi a b x y : Nat)
        (la : lo ≤ a) (lb : lo ≤ b) (ah : a ≤ hi) (bh : b ≤ hi) :
        lo * (x + y) ≤ a * x + b * y ∧ a * x + b * y ≤ hi * (x + y) := by
      constructor
      · simpa [Nat.mul_add] using Nat.add_le_add (Nat.mul_le_mul_right x la) (Nat.mul_le_mul_right y lb)
      · simpa [Nat.mul_add] using Nat.add_le_add (Nat.mul_le_mul_right x ah) (Nat.mul_le_mul_right y bh)
    """

    public static let linearBounds = weightedBounds + "\n" + """
    theorem vungProof (lo hi a b x y : Nat)
        (la : lo ≤ a) (lb : lo ≤ b) (ah : a ≤ hi) (bh : b ≤ hi) :
        lo * (x + y) ≤ a * x + b * y ∧ a * x + b * y ≤ hi * (x + y) :=
      weightedBounds lo hi a b x y la lb ah bh
    #print axioms vungProof
    """

    public static let rectangleContainment = weightedBounds + "\n" + """
    theorem expandProduct (a w x : Nat) : (a + w) * x = a * x + w * x :=
      (Nat.mul_comm (a + w) x).trans ((Nat.mul_add x a w).trans
        ((congrArg (fun n => n + x * w) (Nat.mul_comm x a)).trans
          (congrArg (fun n => a * x + n) (Nat.mul_comm x w))))

    theorem axisFits (a b w limit x y : Nat) (ha : a + w ≤ limit) (hb : b + w ≤ limit) :
        a * x + b * y + w * (x + y) ≤ limit * (x + y) := by
      have split := congrArg (fun n => a * x + b * y + n) (Nat.mul_add w x y)
      have swap := Nat.add_add_add_comm (a * x) (b * y) (w * x) (w * y)
      have left := congrArg (fun n => n + (b * y + w * y)) (expandProduct a w x).symm
      have right := congrArg (fun n => (a + w) * x + n) (expandProduct b w y).symm
      have expands := split.trans (swap.trans (left.trans right))
      have fits := (weightedBounds 0 limit (a + w) (b + w) x y (Nat.zero_le _) (Nat.zero_le _) ha hb).2
      exact Eq.ndrec (motive := fun n => n ≤ limit * (x + y)) fits expands.symm

    theorem vungProof (a b c d w h width height x y : Nat)
        (ha : a + w ≤ width) (hb : b + w ≤ width) (hc : c + h ≤ height) (hd : d + h ≤ height) :
        a * x + b * y + w * (x + y) ≤ width * (x + y) ∧
        c * x + d * y + h * (x + y) ≤ height * (x + y) :=
      ⟨axisFits a b w width x y ha hb, axisFits c d h height x y hc hd⟩
    #print axioms vungProof
    """
}
