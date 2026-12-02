import VungConcurrency
import VungCore

public enum CheckoutRoute: String, CaseIterable, Codable, Hashable, Sendable {
    case catalog, cart, delivery, review, submitting, retry, complete
}

public enum CheckoutDelivery: String, CaseIterable, Codable, Hashable, Sendable {
    case standard, express

    public var cents: Int { self == .standard ? 500 : 1_200 }
}

public struct CheckoutState: Codable, Hashable, Sendable {
    public fileprivate(set) var route: CheckoutRoute = .catalog
    public fileprivate(set) var quantity = 0
    public fileprivate(set) var delivery: CheckoutDelivery = .standard
    public fileprivate(set) var request = RequestSlot()
    public fileprivate(set) var receipts = 0

    public var totalCents: Int { quantity == 0 ? 0 : quantity * 2_400 + delivery.cents }
}

public enum CheckoutAction: String, CaseIterable, Codable, Hashable, Sendable {
    case add, remove, openCart, standard, express, forward, back, submit, cancel
    case successFirst, successSecond, failureFirst, failureSecond

    public static func response(for id: RequestSlot.ID, succeeded: Bool) -> Self? {
        switch (id.generation, succeeded) {
        case (1, true): .successFirst
        case (2, true): .successSecond
        case (1, false): .failureFirst
        case (2, false): .failureSecond
        default: nil
        }
    }

    /// A timeout and an unsuccessful reply have the same local retry transition.
    /// Supply the generation captured when the timer was scheduled.
    public static func timeout(for id: RequestSlot.ID) -> Self? {
        response(for: id, succeeded: false)
    }

    fileprivate var reply: (id: RequestSlot.ID, succeeded: Bool)? {
        switch self {
        case .successFirst: (.init(generation: 1), true)
        case .successSecond: (.init(generation: 2), true)
        case .failureFirst: (.init(generation: 1), false)
        case .failureSecond: (.init(generation: 2), false)
        default: nil
        }
    }
}

public enum Checkout {
    public static let maxQuantity = 3
    public static let maxAttempts: UInt = 2

    public static func model() throws -> FiniteModel<CheckoutState, CheckoutAction> {
        let initial = CheckoutState()
        let actions = CheckoutAction.allCases
        var states = [initial]
        var seen: Set<CheckoutState> = [initial]
        var edges: [Transition<CheckoutState, CheckoutAction>] = []
        var cursor = 0
        while cursor < states.count {
            let state = states[cursor]
            cursor += 1
            for action in actions {
                let next = try destination(from: state, for: action)
                guard state != next else { continue }
                edges.append(.init(state, action, next))
                if seen.insert(next).inserted { states.append(next) }
            }
        }
        return try FiniteModel(states: states, actions: actions, initial: initial, transitions: edges)
    }

    private static func destination(from state: CheckoutState, for action: CheckoutAction) throws -> CheckoutState {
        var next = state
        switch (state.route, action) {
        case (.catalog, .add), (.cart, .add):
            next.quantity = min(maxQuantity, state.quantity + 1)
        case (.catalog, .remove), (.cart, .remove):
            next.quantity = max(0, state.quantity - 1)
        case (.catalog, .openCart): next.route = .cart
        case (.cart, .back): next.route = .catalog
        case (.cart, .forward) where state.quantity > 0: next.route = .delivery
        case (.delivery, .standard): next.delivery = .standard
        case (.delivery, .express): next.delivery = .express
        case (.delivery, .back): next.route = .cart
        case (.delivery, .forward): next.route = .review
        case (.review, .back), (.retry, .back): next.route = .delivery
        case (.review, .submit), (.retry, .submit):
            if state.request.generation < maxAttempts {
                _ = try next.request.begin()
                next.route = .submitting
            }
        case (.submitting, .cancel):
            next.request.cancel()
            next.route = .retry
        case (.submitting, _):
            if let reply = action.reply, reply.id == state.request.active {
                try next.request.finish(reply.id)
                next.receipts = reply.succeeded ? 1 : 0
                next.route = reply.succeeded ? .complete : .retry
            }
        default: break
        }
        return next
    }
}
