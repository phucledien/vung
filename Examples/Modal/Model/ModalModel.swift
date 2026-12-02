import VungCore
import VungLogic
import VungLayout
import VungFlow
import VungMotion

public enum ModalState: String, CaseIterable, Hashable, Sendable {
    case hidden, opening, openingHalf, visible, closing, closingHalf
    /// A deliberately unreachable state for negative verification fixtures.
    case invalid
}

public enum ModalAction: String, CaseIterable, Hashable, Sendable {
    case present, dismiss, tick
}

public enum ModalDestination: Hashable, Sendable { case modal }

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

    // Laws describe allowed observable states; they do not inspect the reducer.
    public static let validity = Invariant<ModalState>(
        id: "modal.valid-state",
        requirement: "The modal never reaches the invalid state.",
        predicate: .not(.oneOf([.invalid]))
    )

    public static func progress(_ state: ModalState) -> UnitProgress? {
        switch state {
        case .hidden, .opening: UnitProgress(0)
        case .openingHalf, .closingHalf: UnitProgress(0.5)
        case .visible, .closing: UnitProgress(1)
        case .invalid: nil
        }
    }

    public static func route(_ state: ModalState) -> ExclusiveRoute<ModalDestination> {
        ExclusiveRoute(state == .hidden || state == .invalid ? nil : .modal)
    }

    public static func canInteract(_ state: ModalState) -> Bool { state == .visible }

    /// Fixed 320 x 640 example viewport, with a 280 x 240 panel.
    public static func panel(_ state: ModalState) -> Rect? {
        guard let progress = progress(state),
              let y = LinearMotion.sample(from: 400, to: 200, at: progress) else { return nil }
        return Rect(x: 20, y: y, width: 280, height: 240)
    }
}
