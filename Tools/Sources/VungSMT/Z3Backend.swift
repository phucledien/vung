import VungVerification

public enum Z3Backend {
    public static let availability = BackendAvailability(
        name: "z3", status: .unsupported,
        reason: "No SMT encoding or Z3 process integration implemented."
    )
}
