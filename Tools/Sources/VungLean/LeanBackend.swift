import VungVerification

public enum LeanBackend {
    public static let availability = BackendAvailability(
        name: "lean", status: .unsupported,
        reason: "No Lean translation, theorem library, or kernel replay implemented."
    )
}
