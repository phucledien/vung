import VungCore
import VungLogic
import VungLayout
import VungFlow
import VungMotion

public enum ModalState: String, CaseIterable, Codable, Hashable, Sendable {
    case hidden, opening, openingHalf, visible, closing, closingHalf
    case invalid
}

public enum ModalAction: String, CaseIterable, Codable, Hashable, Sendable {
    case present, dismiss, tick
}

public enum ModalDestination: Hashable, Sendable { case modal }

public struct ModalObservation: Sendable {
    public let progress: UnitProgress?
    public let route: ExclusiveRoute<ModalDestination>
    public let canInteract: Bool
    public let panel: Rect?
}

public enum ModalExample {
    public static func model() throws -> FiniteModel<ModalState, ModalAction> {
        try FiniteModel(states: ModalState.allCases, actions: ModalAction.allCases,
                        initial: .hidden, transitions: [
            .init(.hidden, .present, .opening),
            .init(.opening, .tick, .openingHalf),
            .init(.openingHalf, .tick, .visible),
            .init(.visible, .dismiss, .closing),
            .init(.closing, .tick, .closingHalf),
            .init(.closingHalf, .tick, .hidden),
            .init(.opening, .dismiss, .hidden),
            .init(.openingHalf, .dismiss, .closingHalf),
            .init(.closing, .present, .visible),
            .init(.closingHalf, .present, .openingHalf),
        ])
    }

    public static let validity = Invariant<ModalState>(
        id: "modal.valid-state",
        requirement: "The modal never reaches the invalid state.",
        predicate: .not(.oneOf([.invalid]))
    )


    public static let projections: ModalProjections = {
        let halfway: ModalProjections.Boolean = .any([.read(.openingHalf), .read(.closingHalf)])
        let open: ModalProjections.Boolean = .any([.read(.visible), .read(.closing)])
        let progress: ModalProjections.Scalar = .select(halfway, then: .literal(0.5),
                                                        otherwise: .select(open, then: .literal(1), otherwise: .literal(0)))
        return try! ModalProjections(scalars: [
            .init(.progress, progress),
            .init(.x, .literal(20)),
            .init(.y, .add(
                .multiply(.subtract(.literal(1), .read(.progress)), .literal(400)),
                .multiply(.read(.progress), .literal(200))
            )),
            .init(.width, .literal(280)),
            .init(.height, .literal(240)),
        ], booleans: [
            .init(.hasPanel, .not(.read(.invalid))),
            .init(.hasRoute, .not(.any([.read(.hidden), .read(.invalid)]))),
            .init(.canInteract, .read(.visible)),
        ])
    }()


    public static func observe(_ state: ModalState) -> ModalObservation {
        try! observe(state, projections: projections)
    }

    public static func observe(_ state: ModalState, projections: ModalProjections) throws -> ModalObservation {
        let fields = try projections.observe(state)
        let hasPanel = try fields.boolean(.hasPanel)
        return try ModalObservation(
            progress: hasPanel ? UnitProgress(fields.scalar(.progress)) : nil,
            route: ExclusiveRoute(fields.boolean(.hasRoute) ? .modal : nil),
            canInteract: fields.boolean(.canInteract),
            panel: hasPanel ? Rect(x: fields.scalar(.x), y: fields.scalar(.y),
                                   width: fields.scalar(.width), height: fields.scalar(.height)) : nil
        )
    }

    public static func progress(_ state: ModalState) -> UnitProgress? { observe(state).progress }
    public static func route(_ state: ModalState) -> ExclusiveRoute<ModalDestination> { observe(state).route }
    public static func canInteract(_ state: ModalState) -> Bool { observe(state).canInteract }
    public static func panel(_ state: ModalState) -> Rect? { observe(state).panel }
}
