import AppKit
import Foundation
import ImageIO
import UniformTypeIdentifiers
import VungExplorer
import VungIR
import VungLaws
import VungVerification

/// Renders the README quick start from the files the QuickStart example writes.
/// Every status, count and trace on screen comes from running the explorer here.
struct QuickStartEvidence {
    let model: ModelSpec
    let laws: [Law]
    let passing: [ModelExploration]
    let brokenRule: Transition
    let removed: Update
    let failing: ModelExploration
    let failingLaw: Law

    init(modelFile: String, lawsFile: String) throws {
        model = try JSONDecoder().decode(ModelSpec.self, from: Data(contentsOf: URL(fileURLWithPath: modelFile)))
        laws = try JSONDecoder().decode([Law].self, from: Data(contentsOf: URL(fileURLWithPath: lawsFile)))
        let validated = try Model(model)
        passing = try laws.map { try ModelExplorer.check(validated, law: $0) }
        guard passing.allSatisfy({ $0.status == .exhaustive }) else { throw DemoError.failedChecks }

        // The same edit the README describes: the lock rule stops counting the last failure.
        var broken = model
        guard let rule = broken.transitions.firstIndex(where: { $0.id == "lock" }),
              let update = broken.transitions[rule].updates.firstIndex(where: { $0.target == "failures" }),
              let law = laws.first(where: { $0.id == "login.lockout" }) else { throw DemoError.failedChecks }
        brokenRule = broken.transitions[rule]
        removed = broken.transitions[rule].updates.remove(at: update)
        let mutated = try Model(broken)
        failing = try ModelExplorer.check(mutated, law: law)
        failingLaw = law
        guard failing.status == .refuted else { throw DemoError.failedChecks }
        // Replay through the production runtime before drawing it as confirmed.
        _ = try ModelWitness(model: mutated, law: law, result: failing).replay()
    }
}

/// Readable infix text for an expression. Parentheses appear only where precedence needs them.
func show(_ expression: Expr, above parent: Int = 0) -> String {
    func flat(_ operands: [Expr], and: Bool) -> [Expr] {
        operands.flatMap { operand -> [Expr] in
            switch operand {
            case .and(let inner) where and: return flat(inner, and: true)
            case .or(let inner) where !and: return flat(inner, and: false)
            default: return [operand]
            }
        }
    }
    func infix(_ level: Int, _ parts: [Expr], _ symbol: String) -> String {
        let body = parts.map { show($0, above: level + 1) }.joined(separator: " \(symbol) ")
        return level < parent ? "(\(body))" : body
    }
    switch expression {
    case .literal(let value): return value.description
    case .state(let id), .param(let id): return id
    case .next(let id): return "next \(id)"
    case .not(.equal(let lhs, let rhs)): return infix(3, [lhs, rhs], "!=")
    case .not(let operand): return "!" + show(operand, above: 6)
    case .or(let operands): return infix(1, flat(operands, and: false), "||")
    case .and(let operands): return infix(2, flat(operands, and: true), "&&")
    case .implies(let lhs, let rhs): return infix(0, [lhs, rhs], "implies")
    case .equal(let lhs, let rhs): return infix(3, [lhs, rhs], "==")
    case .less(.literal(let bound), let rhs): return infix(3, [rhs, .literal(bound)], ">")
    case .lessOrEqual(.literal(let bound), let rhs): return infix(3, [rhs, .literal(bound)], ">=")
    case .less(let lhs, let rhs): return infix(3, [lhs, rhs], "<")
    case .lessOrEqual(let lhs, let rhs): return infix(3, [lhs, rhs], "<=")
    case .add(let lhs, let rhs): return infix(4, [lhs, rhs], "+")
    case .subtract(let lhs, let rhs): return infix(4, [lhs, rhs], "-")
    case .multiply(let lhs, let rhs): return infix(5, [lhs, rhs], "*")
    case .ifThenElse(let condition, let yes, let no):
        return "(\(show(condition)) ? \(show(yes)) : \(show(no)))"
    }
}

private func show(_ update: Update) -> String { "\(update.target) := \(show(update.value))" }

private func show(_ event: Event) -> String {
    guard !event.arguments.isEmpty else { return event.id }
    return event.id + "(" + event.arguments.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" }
        .joined(separator: ", ") + ")"
}

private func wrapped(_ sentence: String, limit: Int) -> [String] {
    var lines: [String] = []
    for word in sentence.split(separator: " ") {
        if let last = lines.last, last.count + word.count + 1 <= limit { lines[lines.count - 1] = last + " " + word }
        else { lines.append(String(word)) }
    }
    return lines
}

private func quickHeader(_ step: String, _ title: String, _ summary: String, status: String, accent: UInt32) {
    text("vung.  /  QUICK START  /  \(step)", 38, 22, size: 15, fill: green, weight: .semibold, mono: true)
    text(title, 38, 53, size: 40, weight: .semibold)
    text(summary, 40, 112, size: 21, fill: muted)
    pill(status, x: 847, y: 66, width: 235, accent: accent)
}

private func quickFooter(_ note: String) {
    line([(38, 522), (1082, 522)], stroke)
    text(note, 40, 541, size: 17, fill: muted)
}

private func command(_ value: String, y: Double) {
    box(58, y, 1004, 40, 0x0C1A15, radius: 8)
    text("$ " + value, 74, y + 10, size: 16, fill: ink, mono: true)
}

private func describe(_ evidence: QuickStartEvidence) {
    quickHeader("1 OF 3", "Describe it as data", "A sign-in screen that locks after three failures.",
                status: "MODEL + LAWS", accent: green)
    box(38, 166, 560, 340, panel, radius: 18)
    text("RULES", 62, 184, size: 13, fill: muted, weight: .medium, mono: true)
    for (index, rule) in evidence.model.transitions.prefix(4).enumerated() {
        let y = 212 + Double(index) * 72
        text(rule.id, 62, y, size: 17, fill: green, weight: .semibold, mono: true)
        text("on \(rule.event)", 160, y + 2, size: 14, fill: muted, mono: true)
        text("when " + show(rule.guard), 62, y + 24, size: 14, mono: true)
        text("set  " + rule.updates.map(show).joined(separator: ", "), 62, y + 44, size: 14, fill: blue, mono: true)
    }
    box(614, 166, 468, 340, panel, radius: 18)
    text("LAWS, WRITTEN SEPARATELY", 638, 184, size: 13, fill: muted, weight: .medium, mono: true)
    for (index, law) in evidence.laws.prefix(3).enumerated() {
        let y = 216 + Double(index) * 94
        text(law.id, 638, y, size: 17, fill: amber, weight: .semibold, mono: true)
        for (row, words) in wrapped(law.requirement, limit: 46).prefix(2).enumerated() {
            text(words, 638, y + 28 + Double(row) * 23, size: 17, fill: ink)
        }
    }
    quickFooter("Guards, updates and laws are expression trees. No closure hides logic from the checker.")
}

private func check(_ evidence: QuickStartEvidence) {
    let first = evidence.passing[0]
    quickHeader("2 OF 3", "Check every reachable state", "The explorer tries every event in every state it can reach.",
                status: "EXHAUSTIVE", accent: green)
    box(38, 166, 1044, 340, panel, radius: 18)
    command("vung check-model login.model.json login.laws.json --all", y: 186)
    for (index, result) in evidence.passing.prefix(3).enumerated() {
        let y = 254 + Double(index) * 78
        let law = evidence.laws[index]
        text(law.id, 74, y, size: 18, weight: .semibold, mono: true)
        text(law.requirement, 74, y + 28, size: 16, fill: muted)
        pill(result.status.rawValue, x: 868, y: y + 6, width: 178, accent: green)
    }
    quickFooter("\(first.visitedStates) reachable states, \(first.acceptedTransitions) accepted transitions, " +
                "\(first.blockedEvents) blocked events. Exit code 0.")
}

private func refute(_ evidence: QuickStartEvidence) {
    quickHeader("3 OF 3", "Break a rule, get the path", "Delete one update and the checker returns the shortest way to fail.",
                status: "REFUTED", accent: red)
    box(38, 166, 1044, 340, panel, radius: 18)
    text("rule \(evidence.brokenRule.id)", 62, 186, size: 15, fill: muted, weight: .medium, mono: true)
    var x = 176.0
    for update in evidence.brokenRule.updates {
        let label = show(update)
        let deleted = update == evidence.removed
        let labelWidth = Double(label.count) * 9.1
        text(label, x, 186, size: 15, fill: deleted ? red : blue, mono: true)
        if deleted {
            line([(x - 3, 196), (x + labelWidth + 3, 196)], red)
            text("deleted", x + labelWidth + 16, 187, size: 13, fill: red, weight: .semibold, mono: true)
        }
        x += labelWidth + 34
    }

    let trace = evidence.failing.counterexample ?? []
    text("SHORTEST COUNTEREXAMPLE, \(trace.count) EVENTS", 62, 232, size: 13, fill: muted, weight: .medium, mono: true)
    let slot = 984.0 / Double(max(trace.count, 1))
    for (index, event) in trace.enumerated() {
        let left = 62 + Double(index) * slot
        box(left, 258, slot - 26, 50, 0x284636, radius: 8)
        text(show(event), left + (slot - 26) / 2, 274, size: 12, weight: .medium, mono: true, centered: true)
        if index < trace.count - 1 { arrow(left + slot - 22, 283, left + slot - 4, green) }
    }

    box(62, 338, 996, 148, 0x3A2622, radius: 12)
    text(evidence.failingLaw.id, 86, 356, size: 18, fill: red, weight: .semibold, mono: true)
    text(evidence.failingLaw.requirement, 86, 386, size: 18, fill: ink)
    let state = (evidence.failing.violatingState?.fields ?? [:]).sorted { $0.key > $1.key }
        .map { "\($0.key) = \($0.value)" }.joined(separator: ",  ")
    text("reached:", 86, 432, size: 16, fill: muted, mono: true)
    text(state, 180, 432, size: 16, fill: red, weight: .semibold, mono: true)
    text("The trace was replayed through the runtime and failed again.", 86, 458, size: 15, fill: muted)
    quickFooter("Exit code 1 fails the build. Fix the rule; the law stays as written.")
}

@MainActor private func frame(_ draw: () -> Void) throws -> CGImage {
    guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                                       bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                       isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
          let context = NSGraphicsContext(bitmapImageRep: bitmap) else { throw DemoError.imageEncoding }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    defer { NSGraphicsContext.restoreGraphicsState() }
    box(0, 0, Double(width), Double(height), 0x10221C, radius: 0)
    draw()
    guard let image = bitmap.cgImage else { throw DemoError.imageEncoding }
    return image
}

/// `VungReadmeAssets quick-start MODEL.json LAWS.json OUTPUT_DIR [FRAMES_DIR]`
@MainActor func renderQuickStart(_ arguments: [String]) throws {
    guard arguments.count >= 3 else { throw DemoError.failedChecks }
    let evidence = try QuickStartEvidence(modelFile: arguments[0], lawsFile: arguments[1])
    let output = URL(fileURLWithPath: arguments[2])
    try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
    let scenes: [(hold: Double, draw: () -> Void)] = [
        (5.0, { describe(evidence) }), (4.0, { check(evidence) }), (6.0, { refute(evidence) }),
    ]
    let encoded = NSMutableData()
    guard let destination = CGImageDestinationCreateWithData(encoded as CFMutableData, UTType.gif.identifier as CFString,
                                                             scenes.count, nil) else { throw DemoError.imageEncoding }
    CGImageDestinationSetProperties(destination, [
        kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0],
    ] as CFDictionary)
    for (index, scene) in scenes.enumerated() {
        let image = try frame(scene.draw)
        CGImageDestinationAddImage(destination, image, [
            kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: scene.hold],
        ] as CFDictionary)
        if arguments.count > 3, let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) {
            let frames = URL(fileURLWithPath: arguments[3])
            try FileManager.default.createDirectory(at: frames, withIntermediateDirectories: true)
            try png.write(to: frames.appendingPathComponent("quick-start-\(index + 1).png"), options: .atomic)
        }
    }
    guard CGImageDestinationFinalize(destination) else { throw DemoError.imageEncoding }
    var gif = encoded as Data
    if gif.starts(with: "GIF87a".utf8) { gif.replaceSubrange(0..<6, with: "GIF89a".utf8) }
    try gif.write(to: output.appendingPathComponent("quick-start.gif"), options: .atomic)
    print("Rendered the quick start as an animated GIF with \(scenes.count) scenes.")
}
