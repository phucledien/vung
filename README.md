<p align="center">
  <img src="assets/hero.svg" alt="Vung. Don't just build it. Prove it." width="100%" />
</p>

# Vung

Vung (Vietnamese **vững**, "steadfast") is a Swift toolkit for building apps with coding agents and knowing the result is right. You state what must always be true. The agent writes the behaviour as a small model. Vung tries every possible sequence of events against your rules, and the app runs that same model.

Tests only cover the cases someone thought of. An agent can ship code that compiles and passes them while a late network reply still overwrites a newer order. Vung finds that sequence and hands it back as a trace you can replay.

> Don't teach AI to write arbitrary code and then verify it. Give AI a programming environment where correctness can be established by construction.

That is the goal. Today Vung checks logic and flow exhaustively; layout, motion and solver proofs are in progress. [Status and plan](PLAN.md)

## How it works

![Unrestricted Swift surrounds a verified boundary. Inside it, Logic and Flow are checked today; Layout and Motion are planned.](assets/boundary.svg)

The agent stays free where mistakes are cheap: networking, styling, logging. Behaviour that must not go wrong lives in a core it cannot get wrong silently.

![A model written by the agent and laws approved by a human meet in a typed IR, which feeds verification and the runtime.](assets/architecture.svg)

- **Model.** State, events and rules, written as data by the agent.
- **Laws.** What must always hold, written apart from the model and approved by you.
- **One representation.** The checker and the app read the same model, so what was checked is what runs. [Running a model in an app](Sources/VungRuntime/README.md) Checking tools never link into the app.

[Architecture](ARCHITECTURE.md) · [Semantics](docs/SEMANTICS.md)

## Hand it to your agent

Paste this into Claude Code, Codex or any coding agent, in the repository of your Swift package.

```text
Use Vung (https://github.com/phucledien/vung) to specify and check this app's
behaviour before writing UI code.

1. Clone vung into .vung/ and add .vung/ to .gitignore. Read .vung/README.md,
   .vung/Sources/VungIR/README.md and .vung/Sources/VungLaws/README.md.
2. Add the VungIR, VungLaws and VungRuntime products to Package.swift, plus an
   executable target "Specs" that writes model.json and laws.json. Start from
   .vung/Examples/QuickStart.
3. Ask me what the feature must guarantee. Draft the laws first, each with a
   one-sentence description, and stop for my approval. Do not write the model
   until I approve them.
4. Write the model as a ModelSpec, then run:
   swift run Specs
   swift run --package-path .vung/Tools vung check-model model.json laws.json --all --replay-dir replays
5. On REFUTED, read the counterexample and fix the model. Never change, weaken
   or delete a law to make a check pass. Ask me instead.
6. BOUNDED, UNKNOWN and UNSUPPORTED mean "not checked". Report every law's
   status exactly as printed.
7. Drive the app from ModelRuntime. Keep networking, storage and styling
   outside the model, as effects.
```

## Quick start

You need Swift 6 on macOS or Linux. To watch it run before touching your own code:

```sh
git clone https://github.com/phucledien/vung.git && cd vung
swift run --package-path Examples/QuickStart
swift run --package-path Tools vung check-model login.model.json login.laws.json --all
```

![Three scenes: sign-in rules and laws, all three laws reported exhaustive, then one deleted update refuted with a six-event counterexample.](assets/quick-start.gif)

The picture is drawn from the checker's real output for this example. [Example source](Examples/QuickStart/Sources/QuickStart/README.md) · [Renderer](scripts/ReadmeAssets/Sources/VungReadmeAssets/README.md)

### 1. Add the package

```swift
.package(url: "https://github.com/phucledien/vung.git", branch: "main")

// pick the products you need
.product(name: "VungIR", package: "vung"),       // models
.product(name: "VungLaws", package: "vung"),     // laws
.product(name: "VungRuntime", package: "vung"),  // run a model in the app
.product(name: "VungLayout", package: "vung"),
.product(name: "VungMotion", package: "vung"),
```

### 2. Write the spec

The snippets are from the sign-in example: a screen that locks after three failed attempts. [Whole file](Examples/QuickStart/Sources/QuickStart/main.swift)

**Model.** Fields, events and guarded rules.

```swift
StateDecl("screen", .enumeration(["form", "loading", "home", "locked"]), initial: "form"),
StateDecl("failures", .int(min: 0, max: 3), initial: 0),

Transition("lock", on: "result", when: (screen .== .tag("loading")) && !.param("ok") && failures >= 2,
           set: ["screen": .tag("locked"), "failures": failures + 1]),
```

**Logic.** A value that must never go wrong, checked in every reachable state.

```swift
.invariant("login.lockout", "The account is locked exactly when three sign-ins have failed.",
           (screen .== .tag("locked")) .== (failures .== 3)),
```

**Flow.** No dead ends: a spinner must always have a way out.

```swift
.canReach("login.no-dead-end", "A pending sign-in can always finish.",
          from: screen .== .tag("loading"), to: screen .!= .tag("loading")),
```

**Layout.** Does it fit, edges included? Checked on the rectangles you pass, not from a model yet.

```swift
let viewport = IntegralRect(x: 0, y: 0, width: 320, height: 640)!
let button = IntegralRect(x: 276, y: 40, width: 44, height: 44)!
precondition(viewport.contains(button))
```

**Motion.** An interrupted animation continues from where it was. Checked on the moments you sample, not from a model yet.

```swift
let opening = InterruptibleMotion(start: UnitProgress(0)!, target: UnitProgress(1)!, startedAt: 10, duration: 2)!
let closing = opening.retarget(to: UnitProgress(0)!, at: 11, fullDuration: 2)!
precondition(closing.start.value == 0.5)   // no jump
```

### 3. Approve the laws

Let the agent draft both the laws and the model, but read the laws yourself. Each one carries a plain sentence, so the review is short: is this sentence what I want?

- Keep the laws in their own file, such as `Sources/Specs/Laws.swift`.
- Add that file to `CODEOWNERS` so a change to it needs your review.
- A failing check is fixed in the model. A law changes only when you change your mind.

Vung does not enforce this approval yet. Your pull request review does.

### 4. Check

```sh
swift run Specs
swift run --package-path .vung/Tools vung check-model model.json laws.json --all --replay-dir replays
```

`EXHAUSTIVE` means every reachable state was visited and the law held. `REFUTED` comes with the shortest sequence of events that breaks the law, and `vung replay` runs it through the real runtime. The `vung` tool is not installable on its own yet, which is why it runs from a clone. [Reading a result](Tools/Sources/VungCLI/README.md#reading-a-result)

### 5. Gate CI

The command exits 0 only when every law holds, 1 when one is refuted and 2 when something could not be checked.

```yaml
# .github/workflows/vung.yml
name: vung
on: [push, pull_request]
jobs:
  check:
    runs-on: macos-15
    steps:
      - uses: actions/checkout@v4
      - uses: actions/checkout@v4
        with: { repository: phucledien/vung, path: .vung }
      - run: swift run Specs
      - run: swift run --package-path .vung/Tools vung check-model model.json laws.json --all
```

## Packages

Each product can be imported on its own. Follow a link for its guide and examples.

| Product | Use it to | Status |
| --- | --- | --- |
| [VungCore](Sources/VungCore/README.md) | Legacy finite table: states, actions, transitions and typed projections. | Legacy, pending removal |
| [VungIR](Sources/VungIR/README.md) | Declare typed fields, parameterized events, guarded rules and effects as data. | Works |
| [VungLaws](Sources/VungLaws/README.md) | State invariants, pre/post conditions and recovery over model fields. | Works |
| [VungRuntime](Sources/VungRuntime/README.md) | Dispatch events through a state-owning runtime (`ModelRuntime`), or legacy actions through `Machine`. | Works |
| [VungLogic](Sources/VungLogic/README.md) | Legacy laws over finite-table states, edges and fixed action sequences. | Legacy, pending removal |
| [VungFlow](Sources/VungFlow/README.md) | Represent a single active destination. | Swift helper |
| [VungLayout](Sources/VungLayout/README.md) | Check rectangle dimensions and containment. | Swift helper, not model-checked |
| [VungMotion](Sources/VungMotion/README.md) | Sample linear motion and retarget an interrupted segment. | Swift helper, not model-checked |
| [VungConcurrency](Sources/VungConcurrency/README.md) | Match asynchronous replies to the currently active request. | Swift helper |
| [VungDesign](Sources/VungDesign/README.md) | Use shared interaction sizes, spacing and color contrast calculations. | Outside the checking scope |
| [VungSwiftUI](Sources/VungSwiftUI/README.md) | Bind a model to native controls on Apple platforms. | Binds the legacy table only |
| [Vung](Sources/Vung/README.md) | Adopt the umbrella product and interpolate a contained panel. | Umbrella |

Development tools live in a separate package under `Tools/` and never link into an app. [CLI](Tools/Sources/VungCLI/README.md) · [Explorer](Tools/Sources/VungExplorer/README.md) · [Evidence types](Tools/Sources/VungVerification/README.md) · [Lean](Tools/Sources/VungLean/README.md) · [Z3](Tools/Sources/VungSMT/README.md)

## Learn more

| | |
| --- | --- |
| Examples | [QuickStart](Examples/QuickStart/Sources/QuickStart/README.md) (sign-in) · [Workbench](Examples/Workbench/README.md) (checkout with late replies, [model](Examples/Workbench/Model/README.md), [contract](Examples/Workbench/SPEC.md)) · [Modal](Examples/Modal/Model/README.md) (legacy table, [native demo](Examples/Modal/App/Sources/VungModalDemo/README.md)) |
| Reference | [CLI](Tools/Sources/VungCLI/README.md) · [Semantics](docs/SEMANTICS.md) · [JSON format](docs/IR.md) · [What a result does and does not prove](docs/PROOF_POLICY.md) |
| Project | [Status and plan](PLAN.md) · [Architecture](ARCHITECTURE.md) · [Validation record](docs/VALIDATION.md) · [Contributor workflow](docs/AGENT_WORKFLOW.md) · [Benchmarks](benchmarks/README.md) · [MIT license](LICENSE) |

To contribute, run `swift test`, `swift test --package-path Tools`, `python3 scripts/check_cli.py` and `python3 scripts/check_structure.py` before opening a pull request.
