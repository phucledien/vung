import VungIR
import VungLaws

/// The checkout as a guarded model: every transition, guard and law below is data.
/// It covers the same behavior as the finite table in Checkout.swift, with replies
/// carried by one parameterized event and payment requests emitted as effects.
public enum GuardedCheckout {
    public static let maxQuantity: Int64 = 3
    public static let maxAttempts: Int64 = 2

    private static let route = Expr.state("route")
    private static let quantity = Expr.state("quantity")
    private static let generation = Expr.state("generation")
    private static let active = Expr.state("active")

    private static func at(_ routes: String...) -> Expr {
        .or(routes.map { route .== .tag($0) })
    }

    public static let spec = ModelSpec(
        id: "checkout",
        state: [
            StateDecl("route", .enumeration(["catalog", "cart", "delivery", "review", "submitting", "retry", "complete"]),
                      initial: "catalog"),
            StateDecl("quantity", .int(min: 0, max: maxQuantity), initial: 0),
            StateDecl("delivery", .enumeration(["standard", "express"]), initial: "standard"),
            StateDecl("generation", .int(min: 0, max: maxAttempts), initial: 0),
            StateDecl("active", .bool, initial: false),
            StateDecl("receipts", .int(min: 0, max: 1), initial: 0),
        ],
        events: [
            EventDecl("add"), EventDecl("remove"), EventDecl("openCart"),
            EventDecl("chooseDelivery", [ParameterDecl("option", .enumeration(["standard", "express"]))]),
            EventDecl("forward"), EventDecl("back"), EventDecl("submit"), EventDecl("cancel"),
            EventDecl("reply", [ParameterDecl("generation", .int(min: 1, max: maxAttempts)),
                                ParameterDecl("succeeded", .bool)]),
        ],
        effects: [
            EffectDecl("requestPayment", [ParameterDecl("generation", .int(min: 1, max: maxAttempts))]),
            EffectDecl("cancelPayment", [ParameterDecl("generation", .int(min: 1, max: maxAttempts))]),
        ],
        transitions: [
            Transition("add", on: "add", when: at("catalog", "cart") && quantity < .literal(.int(maxQuantity)),
                       set: ["quantity": quantity + 1]),
            Transition("remove", on: "remove", when: at("catalog", "cart") && quantity > 0,
                       set: ["quantity": quantity - 1]),
            Transition("open-cart", on: "openCart", when: at("catalog"), set: ["route": .tag("cart")]),
            Transition("cart-back", on: "back", when: at("cart"), set: ["route": .tag("catalog")]),
            Transition("cart-forward", on: "forward", when: at("cart") && quantity > 0,
                       set: ["route": .tag("delivery")]),
            Transition("choose-delivery", on: "chooseDelivery", when: at("delivery"),
                       set: ["delivery": .param("option")]),
            Transition("delivery-back", on: "back", when: at("delivery"), set: ["route": .tag("cart")]),
            Transition("delivery-forward", on: "forward", when: at("delivery"), set: ["route": .tag("review")]),
            Transition("review-back", on: "back", when: at("review", "retry"), set: ["route": .tag("delivery")]),
            Transition("submit", on: "submit",
                       when: at("review", "retry") && generation < .literal(.int(maxAttempts)),
                       set: ["generation": generation + 1, "active": true, "route": .tag("submitting")],
                       emit: [Emit("requestPayment", ["generation": generation + 1])]),
            Transition("cancel", on: "cancel", when: at("submitting"),
                       set: ["active": false, "route": .tag("retry")],
                       emit: [Emit("cancelPayment", ["generation": generation])]),
            Transition("reply-success", on: "reply",
                       when: at("submitting") && active && (.param("generation") .== generation) && .param("succeeded"),
                       set: ["active": false, "receipts": 1, "route": .tag("complete")]),
            Transition("reply-failure", on: "reply",
                       when: at("submitting") && active && (.param("generation") .== generation) && !.param("succeeded"),
                       set: ["active": false, "receipts": 0, "route": .tag("retry")]),
        ]
    )

    public static func model() throws -> Model { try Model(spec) }

    /// The bounds and environment every result below depends on.
    public static let assumptions = [
        "At most three items and two payment attempts per order",
        "Events are dispatched one at a time and each step is atomic",
        "Every payment reply is an explicit event carrying the generation of its attempt",
    ]

    /// The Workbench contract. These read fields only and are written apart from the transitions above.
    public static let laws: [Law] = [
        .invariant("checkout.quantity", "Quantity stays within the cart limit.",
                   0 <= quantity && quantity <= 3, assumptions: assumptions),
        .invariant("checkout.active-request", "Only submission has a live request.",
                   (route .== .tag("submitting")) .== active, assumptions: assumptions),
        .invariant("checkout.single-receipt", "Completion records exactly one receipt.",
                   .state("receipts") .== .ifThenElse(route .== .tag("complete"), 1, 0), assumptions: assumptions),
        .invariant("checkout.nonempty-order", "Delivery and payment require a nonempty cart.",
                   at("catalog", "cart") || quantity > 0, assumptions: assumptions),
        .prePost("checkout.stale-reply", "Only a reply to the live attempt may change the order.", on: "reply",
                 active && (.param("generation") .== generation), assumptions: assumptions),
        .canReach("checkout.recover", "Every reachable pending payment has a path to retry or completion.",
                  from: route .== .tag("submitting"), to: at("retry", "complete"), assumptions: assumptions),
    ]
}
