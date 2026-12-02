import VungCore
import VungLogic

public typealias CheckoutLaw = FiniteLaw<CheckoutState, CheckoutAction, String, String>

extension Checkout {
    public static func recoveryLaw(for model: FiniteModel<CheckoutState, CheckoutAction>) -> FiniteRecoveryLaw<CheckoutState> {
        FiniteRecoveryLaw(id: "checkout.recover",
                          requirement: "Every reachable pending payment has a path to retry or completion.",
                          sources: model.states.filter { $0.route == .submitting },
                          destinations: model.states.filter { $0.route == .retry || $0.route == .complete })
    }

    public static func laws(for model: FiniteModel<CheckoutState, CheckoutAction>) -> [CheckoutLaw] {
        // The Workbench contract sets this limit independently of the cart implementation.
        let quantityInRange = model.states.filter { (0...3).contains($0.quantity) }
        let requestConsistent = model.states.filter { ($0.route == .submitting) == ($0.request.active != nil) }
        let receiptConsistent = model.states.filter { $0.receipts == ($0.route == .complete ? 1 : 0) }
        let cartRequired = model.states.filter {
            $0.route == .catalog || $0.route == .cart || $0.quantity > 0
        }
        let stateLaws = [
            ("checkout.quantity", "Quantity stays within the cart limit.", quantityInRange),
            ("checkout.active-request", "Only submission has a live request.", requestConsistent),
            ("checkout.single-receipt", "Completion records exactly one receipt.", receiptConsistent),
            ("checkout.nonempty-order", "Delivery and payment require a nonempty cart.", cartRequired),
        ].map { id, requirement, allowed in
            CheckoutLaw(id: id, requirement: requirement, scope: .state, predicate: .any(allowed.map {
                .read(.stateIs(.source, $0))
            }))
        }

        // The names identify the originating attempt, even if a faulty handler decodes them differently.
        let callbacks: [(action: CheckoutAction, generation: UInt)] = [
            (.successFirst, 1), (.successSecond, 2), (.failureFirst, 1), (.failureSecond, 2),
        ]
        let staleReplies = model.states.map { state -> CheckoutLaw.Predicate in
            let stale = callbacks.filter { $0.generation != state.request.active?.generation }
            return .any([
                .not(.all([.read(.stateIs(.source, state)), .any(stale.map { .read(.actionIs($0.action)) })])),
                .read(.stateIs(.target, state)),
            ])
        }
        return stateLaws + [CheckoutLaw(id: "checkout.stale-reply",
                                       requirement: "A stale reply leaves the order unchanged.",
                                       scope: .edge, predicate: .all(staleReplies))]
    }
}
