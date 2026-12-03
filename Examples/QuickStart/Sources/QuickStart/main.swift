import Foundation
import VungIR
import VungLaws
import VungRuntime

// 1. The model: what the user can do, as data.
let screen = Expr.state("screen")
let failures = Expr.state("failures")

let login = ModelSpec(
    id: "login",
    state: [
        StateDecl("screen", .enumeration(["form", "loading", "home", "locked"]), initial: "form"),
        StateDecl("failures", .int(min: 0, max: 3), initial: 0),
    ],
    events: [
        EventDecl("submit"),
        EventDecl("result", [ParameterDecl("ok", .bool)]),
    ],
    effects: [EffectDecl("signIn")],
    transitions: [
        Transition("submit", on: "submit", when: screen .== .tag("form"),
                   set: ["screen": .tag("loading")], emit: [Emit("signIn")]),
        Transition("success", on: "result", when: (screen .== .tag("loading")) && .param("ok"),
                   set: ["screen": .tag("home"), "failures": 0]),
        Transition("failure", on: "result", when: (screen .== .tag("loading")) && !.param("ok") && failures < 2,
                   set: ["screen": .tag("form"), "failures": failures + 1]),
        Transition("lock", on: "result", when: (screen .== .tag("loading")) && !.param("ok") && failures >= 2,
                   set: ["screen": .tag("locked"), "failures": failures + 1]),
    ]
)

// 2. The laws: what must always be true, written separately from the rules.
let laws: [Law] = [
    .invariant("login.lockout", "The account is locked exactly when three sign-ins have failed.",
               (screen .== .tag("locked")) .== (failures .== 3)),
    .prePost("login.home-needs-success", "Only a successful result opens the home screen.", on: "result",
             .implies(.next("screen") .== .tag("home"), .param("ok"))),
    .canReach("login.no-dead-end", "A pending sign-in can always finish.",
              from: screen .== .tag("loading"), to: screen .!= .tag("loading")),
]

// 3. The app runs the same model.
var runtime = ModelRuntime(model: try Model(login))
guard case .accepted(let step) = runtime.dispatch(Event("submit")) else { fatalError() }
precondition(step.effects == [EffectRequest("signIn")])          // your code performs the sign-in
runtime.dispatch(Event("result", ["ok": true]))                  // and reports the result as an event
precondition(runtime.state["screen"] == "home")
precondition(runtime.dispatch(Event("submit")) == .blocked)      // no rule allows it here: nothing changes

// 4. Write both as JSON for the checker.
let encoder = JSONEncoder()
encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
try encoder.encode(login).write(to: URL(fileURLWithPath: "login.model.json"))
try encoder.encode(laws).write(to: URL(fileURLWithPath: "login.laws.json"))
print("Wrote login.model.json and login.laws.json")
