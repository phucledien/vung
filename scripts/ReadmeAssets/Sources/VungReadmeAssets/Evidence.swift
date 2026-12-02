import VungCore
import VungExplorer
import VungLayout
import VungModalExample
import VungRuntime

enum DemoError: Error {
    case missingProjection(ModalState)
    case failedChecks
    case invalidCounterexample
    case imageEncoding
}

struct DemoEvidence: Encodable {
    struct Sample: Encodable {
        let action: String
        let state: String
        let route: String
        let progress: Double
        let x: Double
        let y: Double
        let width: Double
        let height: Double

        init(action: String, state: ModalState) throws {
            guard let panel = ModalExample.panel(state), let motion = ModalExample.progress(state) else {
                throw DemoError.missingProjection(state)
            }
            self.action = action
            self.state = state.rawValue
            route = ModalExample.route(state).destination == .modal ? "modal" : "none"
            progress = motion.value
            x = panel.x
            y = panel.y
            width = panel.width
            height = panel.height
        }
    }

    struct Logic: Encodable {
        let status: String
        let law: String
        let semantics: String
        let reachableStates: Int
        let checkedEdges: Int
    }

    struct Layout: Encodable {
        let status: String
        let viewportWidth: Double
        let viewportHeight: Double
        let checkedSamples: Int
        let panel: Sample
        let shiftedX: Double
        let overflow: Double
    }

    struct Flow: Encodable {
        let status: String
        let checkedSamples: Int
        let expectedRoutes: [String]
    }

    struct Motion: Encodable {
        let status: String
        let progressSamples: [Double]
        let reversalPairs: [[Double]]
    }

    struct Counterexample: Encodable {
        let status: String
        let law: String
        let changedEdge: String
        let actions: [String]
        let before: [String]
        let after: [String]
    }

    let logic: Logic
    let layout: Layout
    let flow: Flow
    let motion: Motion
    let counterexample: Counterexample
    let trace: [Sample]

    init() throws {
        let model = try ModalExample.model()
        let report = try Explorer.check(model, law: ModalExample.validity)
        guard report.status == .exhaustive else { throw DemoError.failedChecks }
        logic = Logic(status: report.status.rawValue, law: report.lawID, semantics: report.semantics,
                      reachableStates: report.visitedStates, checkedEdges: report.checkedTransitions)

        let actions: [ModalAction] = [.present, .tick, .dismiss, .present, .tick, .dismiss, .tick, .tick]
        var runtime = Machine(model: model)
        var samples = [try Sample(action: "initial", state: runtime.state)]
        for action in actions {
            let state = try runtime.send(action)
            samples.append(try Sample(action: action.rawValue, state: state))
        }
        trace = samples

        guard let viewport = Rect(x: 0, y: 0, width: 320, height: 640),
              samples.allSatisfy({ sample in
                  guard let panel = Rect(x: sample.x, y: sample.y, width: sample.width, height: sample.height) else {
                      return false
                  }
                  return viewport.contains(panel)
              }), let panel = samples.first(where: { $0.state == ModalState.visible.rawValue }),
              let shifted = Rect(x: panel.x + 40, y: panel.y, width: panel.width, height: panel.height),
              !viewport.contains(shifted) else { throw DemoError.failedChecks }
        layout = Layout(status: "TESTED", viewportWidth: viewport.width, viewportHeight: viewport.height,
                        checkedSamples: samples.count, panel: panel, shiftedX: shifted.x,
                        overflow: shifted.x + shifted.width - viewport.width)

        let expectedRoutes = ["none", "modal", "modal", "modal", "modal", "modal", "modal", "modal", "none"]
        guard samples.map(\.route) == expectedRoutes else { throw DemoError.failedChecks }
        flow = Flow(status: "TESTED", checkedSamples: samples.count, expectedRoutes: expectedRoutes)

        let expectedProgress = [0.0, 0, 0.5, 0.5, 0.5, 1, 1, 0.5, 0]
        let actualProgress = samples.map(\.progress)
        guard actualProgress == expectedProgress else { throw DemoError.failedChecks }
        motion = Motion(status: "TESTED", progressSamples: actualProgress,
                        reversalPairs: [[actualProgress[2], actualProgress[3]], [actualProgress[3], actualProgress[4]]])

        let changedTransitions = model.transitions.map { edge in
            let isFault = edge.from == .openingHalf && edge.action == .dismiss
            return Transition(edge.from, edge.action, isFault ? .invalid : edge.to)
        }
        let mutant = try FiniteModel(states: model.states, actions: model.actions,
                                    initial: model.initial, transitions: changedTransitions)
        let failure = try Explorer.check(mutant, law: ModalExample.validity)
        guard failure.status == .refuted, let actions = failure.counterexample,
              actions == [.present, .tick, .dismiss], let violation = failure.violatingState else {
            throw DemoError.invalidCounterexample
        }
        let originalReplay = try Self.replay(actions, on: model)
        let mutantReplay = try Self.replay(actions, on: mutant)
        guard originalReplay.last == .closingHalf, mutantReplay.last == violation,
              !ModalExample.validity.predicate.holds(in: violation) else { throw DemoError.invalidCounterexample }
        counterexample = Counterexample(status: failure.status.rawValue, law: failure.lawID,
                                       changedEdge: "openingHalf + dismiss -> invalid", actions: actions.map(\.rawValue),
                                       before: originalReplay.map(\.rawValue), after: mutantReplay.map(\.rawValue))
    }

    private static func replay(_ actions: [ModalAction], on model: FiniteModel<ModalState, ModalAction>) throws -> [ModalState] {
        var machine = Machine(model: model)
        let initial = machine.state
        return [initial] + (try actions.map { try machine.send($0) })
    }
}
