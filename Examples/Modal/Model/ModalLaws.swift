import VungCore
import VungLogic

public enum ModalScalarField: String, Codable, Hashable, Sendable {
    case progress, x, y, width, height
}

public enum ModalBooleanField: String, Codable, Hashable, Sendable {
    case hasPanel, hasRoute, canInteract
}

public typealias ModalProjections = FiniteProjections<ModalState, ModalScalarField, ModalBooleanField>
public typealias ModalLaw = FiniteLaw<ModalState, ModalAction, ModalScalarField, ModalBooleanField>

public enum ModalLaws {
    public static let validity = ModalLaw(id: ModalExample.validity.id, requirement: ModalExample.validity.requirement,
                                          scope: .state, predicate: .not(.read(.stateIs(.source, .invalid))))

    public static let route = ModalLaw(
        id: "modal.route", requirement: "Hidden has no destination and every active state has exactly one.",
        scope: .state, predicate: .equivalent(
            .not(.any([.read(.stateIs(.source, .hidden)), .read(.stateIs(.source, .invalid))])),
            .read(.field(.source, .hasRoute))
        )
    )

    public static let interaction = ModalLaw(
        id: "modal.interaction", requirement: "Only the visible state allows interaction.",
        scope: .state, predicate: .equivalent(.read(.stateIs(.source, .visible)), .read(.field(.source, .canInteract)))
    )

    public static let containment: ModalLaw = {
        let x: Expressions<ModalLaw.Inputs>.Scalar = .read(.field(.source, .x))
        let y: Expressions<ModalLaw.Inputs>.Scalar = .read(.field(.source, .y))
        let width: Expressions<ModalLaw.Inputs>.Scalar = .read(.field(.source, .width))
        let height: Expressions<ModalLaw.Inputs>.Scalar = .read(.field(.source, .height))
        return ModalLaw(
            id: "modal.containment", requirement: "The panel stays within the 320 by 640 viewport at valid samples.",
            scope: .state, predicate: .any([
                .read(.stateIs(.source, .invalid)),
                .all([
                    .read(.field(.source, .hasPanel)),
                    .lessThanOrEqual(.literal(0), x),
                    .lessThanOrEqual(.literal(0), y),
                    .lessThanOrEqual(.literal(0), width),
                    .lessThanOrEqual(.literal(0), height),
                    .lessThanOrEqual(.add(x, width), .literal(320)),
                    .lessThanOrEqual(.add(y, height), .literal(640)),
                ]),
            ])
        )
    }()

    public static let reversal: ModalLaw = {
        let reverses: ModalLaw.Predicate = .any([
            .all([.read(.actionIs(.dismiss)),
                  .any([.read(.stateIs(.source, .opening)), .read(.stateIs(.source, .openingHalf))])]),
            .all([.read(.actionIs(.present)),
                  .any([.read(.stateIs(.source, .closing)), .read(.stateIs(.source, .closingHalf))])]),
        ])
        return ModalLaw(
            id: "modal.reversal", requirement: "Changing direction preserves the current progress sample.",
            scope: .edge, predicate: .any([
                .not(reverses),
                .all([
                    .read(.field(.source, .hasPanel)), .read(.field(.target, .hasPanel)),
                    .equal(.read(.field(.source, .progress)), .read(.field(.target, .progress))),
                ]),
            ])
        )
    }()

    public static let completion = ModalLaw(
        id: "modal.completion", requirement: "Two ticks finish an uninterrupted opening or closing.",
        scope: .path, continuation: [.tick, .tick], predicate: .all([
            .any([.not(.read(.stateIs(.source, .opening))), .read(.stateIs(.target, .visible))]),
            .any([.not(.read(.stateIs(.source, .closing))), .read(.stateIs(.target, .hidden))]),
        ])
    )

    public static let all = [validity, route, interaction, containment, reversal, completion]
}
