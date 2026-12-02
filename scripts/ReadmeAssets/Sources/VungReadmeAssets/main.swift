import AppKit
import Foundation
import ImageIO
import UniformTypeIdentifiers

enum Scene: String, CaseIterable {
    case overview = "Overview"
    case logic = "Logic"
    case layout = "UI / Layout"
    case flow = "Flow"
    case motion = "Motion"
    case failure = "Counterexample"
    case restored = "Restore and recheck"

    var hold: Double {
        switch self {
        case .failure: 4.0
        case .overview, .restored: 3.0
        default: 2.6
        }
    }
}

let width = 1120
let height = 580
let ink: UInt32 = 0xEBF6EF
let muted: UInt32 = 0xA4BAAC
let green: UInt32 = 0xA7EBC4
let amber: UInt32 = 0xEED39D
let red: UInt32 = 0xFFAFA0
let surface: UInt32 = 0x1A3127

func color(_ hex: UInt32) -> NSColor {
    NSColor(srgbRed: Double((hex >> 16) & 255) / 255,
            green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255, alpha: 1)
}

func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ fill: UInt32, radius: Double = 12) {
    let rect = NSRect(x: x, y: Double(height) - y - h, width: w, height: h)
    color(fill).setFill()
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
}

func text(_ value: String, _ x: Double, _ y: Double, size: Double = 17,
          fill: UInt32 = ink, weight: NSFont.Weight = .regular, mono: Bool = false) {
    let font = mono ? NSFont.monospacedSystemFont(ofSize: size, weight: weight)
                    : NSFont.systemFont(ofSize: size, weight: weight)
    let line = NSAttributedString(string: value, attributes: [.font: font, .foregroundColor: color(fill)])
    line.draw(at: NSPoint(x: x, y: Double(height) - y - line.size().height))
}

func card(title: String, summary: String, status: String, x: Double, y: Double, selected: Bool) {
    let accent = status == "REFUTED" ? red : status == "EXHAUSTIVE" ? green : amber
    box(x, y, 265, 118, selected ? 0x274737 : surface)
    if selected { box(x, y + 13, 3, 92, accent, radius: 1.5) }
    text(title, x + 19, y + 14, size: 24, weight: .semibold)
    text(summary, x + 19, y + 53, size: 16, fill: muted)
    text(status, x + 19, y + 84, size: 13, fill: accent, weight: .semibold, mono: true)
}

func detail(_ scene: Scene, evidence: DemoEvidence) {
    box(617, 129, 463, 354, 0x172A23, radius: 16)
    text(scene.rawValue.uppercased(), 643, 152, size: 13,
         fill: scene == .failure ? red : green, weight: .semibold, mono: true)
    switch scene {
    case .overview:
        text("One model. Four checks.", 643, 185, size: 30, weight: .semibold)
        text("Write the laws beside the executable model.", 643, 239, fill: muted)
        box(643, 289, 409, 47, 0x254537)
        text("MODEL + INDEPENDENT LAWS", 658, 303, size: 15, fill: green, mono: true)
        text("↓", 655, 341, size: 23, fill: muted, weight: .medium)
        box(643, 382, 409, 47, surface)
        text("CHECKS + REPLAYABLE EVIDENCE", 658, 396, size: 15, fill: ink, mono: true)
    case .logic:
        text("Is an invalid state reachable?", 643, 185, size: 26, weight: .semibold)
        text(evidence.logic.law, 643, 238, fill: muted, mono: true)
        box(643, 289, 193, 94, 0x254537)
        box(848, 289, 204, 94, 0x254537)
        text("\(evidence.logic.reachableStates)", 662, 300, size: 33, fill: green, weight: .semibold, mono: true)
        text("reachable states", 662, 347, size: 15, fill: muted)
        text("\(evidence.logic.checkedEdges)", 867, 300, size: 33, fill: green, weight: .semibold, mono: true)
        text("state/action edges", 867, 347, size: 15, fill: muted)
        text("The finite explorer closes the reachable graph.", 643, 425, size: 16, fill: muted)
    case .layout:
        text("Does the panel fit?", 643, 185, size: 30, weight: .semibold)
        text("Fixed model viewport", 643, 261, fill: muted)
        text("\(Int(evidence.layout.viewportWidth)) × \(Int(evidence.layout.viewportHeight)) pt", 643, 291, size: 29, fill: green, mono: true)
        text("\(evidence.layout.checkedSamples) sampled rectangles inside", 643, 344, size: 17)
        text("Model geometry check", 643, 424, size: 16, fill: muted)
        if let sample = evidence.trace.first(where: { $0.state == "visible" }) {
            let scale = 0.30
            box(942, 247, evidence.layout.viewportWidth * scale, evidence.layout.viewportHeight * scale, 0x3A5748)
            box(942 + sample.x * scale, 247 + sample.y * scale,
                sample.width * scale, sample.height * scale, 0x8ED8AA, radius: 7)
        }
    case .flow:
        text("Does the route follow the model?", 643, 185, size: 24, weight: .semibold)
        text("Route on presentation and dismissal", 643, 240, fill: muted)
        let routes = [evidence.flow.expectedRoutes.first!, evidence.flow.expectedRoutes[1],
                      evidence.flow.expectedRoutes.last!]
        for (index, route) in routes.enumerated() {
            let x = 643 + Double(index) * 141
            box(x, 293, 115, 57, index == 1 ? 0x30523F : surface)
            text(route, x + 20, 310, size: 18, fill: index == 1 ? green : ink, mono: true)
            if index < 2 { text("→", x + 119, 309, fill: muted) }
        }
        text("\(evidence.flow.checkedSamples) route observations matched the expected trace.", 643, 425, size: 16, fill: muted)
    case .motion:
        text("Does reversal keep its progress?", 643, 185, size: 25, weight: .semibold)
        text("Sampled opening, then a dismiss event", 643, 240, fill: muted)
        let progress = evidence.motion.reversalPairs[0]
        box(643, 287, 110, 61, 0x254537)
        box(939, 287, 113, 61, 0x254537)
        text("\(progress[0])", 662, 300, size: 28, fill: green, mono: true)
        text("dismiss →", 774, 307, size: 18, fill: muted, mono: true)
        text("\(progress[1])", 958, 300, size: 28, fill: green, mono: true)
        text("Opening halfway", 643, 364, size: 15, fill: muted)
        text("Closing halfway", 935, 364, size: 15, fill: muted)
        text("Discrete progress samples from the runtime trace.", 643, 425, size: 16, fill: muted)
    case .failure:
        text("One changed edge breaks the law.", 643, 185, size: 24, weight: .semibold)
        text(evidence.counterexample.changedEdge, 643, 237, size: 16, fill: red, mono: true)
        box(643, 287, 409, 52, 0x412B24)
        text(evidence.counterexample.actions.joined(separator: " → "), 660, 301,
             size: 18, fill: ink, weight: .medium, mono: true)
        text("Replayed terminal state", 643, 368, size: 16, fill: muted)
        text(evidence.counterexample.after.last!, 643, 402, size: 27, fill: red, weight: .medium, mono: true)
    case .restored:
        text("Restore the edge. Replay again.", 643, 185, size: 25, weight: .semibold)
        text(evidence.counterexample.actions.joined(separator: " → "), 643, 237, size: 16, fill: muted, mono: true)
        box(643, 289, 409, 61, 0x254537)
        text("→ \(evidence.counterexample.before.last!)", 659, 305, size: 23, fill: green, weight: .medium, mono: true)
        text("The original model closes with \(evidence.logic.checkedEdges) checked edges.", 643, 386, size: 16, fill: muted)
        text("vung check modal", 643, 425, size: 17, fill: ink, mono: true)
    }
}

@MainActor func render(_ scene: Scene, evidence: DemoEvidence) throws -> CGImage {
    guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                                       bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                       isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
          let context = NSGraphicsContext(bitmapImageRep: bitmap) else { throw DemoError.imageEncoding }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    defer { NSGraphicsContext.restoreGraphicsState() }

    box(0, 0, Double(width), Double(height), 0x10221C, radius: 0)
    text("vung.", 40, 23, size: 39, weight: .bold)
    text("VERIFICATION LAYER", 167, 43, size: 14, fill: green, weight: .semibold, mono: true)
    text("FINITE MODAL MODEL", 892, 43, size: 14, fill: muted, mono: true)
    box(40, 103, 1040, 1, 0x416351, radius: 0)

    let broken = scene == .failure
    card(title: "Logic", summary: "State invariant",
         status: broken ? evidence.counterexample.status : evidence.logic.status, x: 40, y: 129,
         selected: scene == .logic || broken || scene == .restored)
    card(title: "UI / Layout", summary: "Panel containment", status: evidence.layout.status,
         x: 322, y: 129, selected: scene == .layout)
    card(title: "Flow", summary: "Route projection", status: evidence.flow.status,
         x: 40, y: 265, selected: scene == .flow)
    card(title: "Motion", summary: "Sampled reversal", status: evidence.motion.status,
         x: 322, y: 265, selected: scene == .motion)
    text(broken ? "Logic fault injected · other tiles show baseline results" : "Baseline · one finite model and its projections",
         40, 414, size: 16, fill: muted)
    text("Layout, flow, and motion use sampled checks.", 40, 446, size: 16, fill: muted)

    detail(scene, evidence: evidence)
    box(40, 509, 1040, 1, 0x416351, radius: 0)
    for (index, item) in Scene.allCases.enumerated() {
        let x = 40 + Double(index) * 149
        if item == scene { box(x, 526, 143, 32, 0x294939, radius: 6) }
        text(item.rawValue, x + 8, 533, size: 13, fill: item == scene ? green : muted, weight: .medium)
    }
    guard let image = bitmap.cgImage else { throw DemoError.imageEncoding }
    return image
}

let output = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "assets")
let evidence = try DemoEvidence()
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

let encodedGIF = NSMutableData()
guard let destination = CGImageDestinationCreateWithData(encodedGIF as CFMutableData,
                                                           UTType.gif.identifier as CFString, Scene.allCases.count, nil) else {
    throw DemoError.imageEncoding
}
CGImageDestinationSetProperties(destination, [
    kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0],
] as CFDictionary)
var preview: Data?
for scene in Scene.allCases {
    let frame = try render(scene, evidence: evidence)
    CGImageDestinationAddImage(destination, frame, [
        kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: scene.hold],
    ] as CFDictionary)
    if scene == .overview {
        preview = NSBitmapImageRep(cgImage: frame).representation(using: .png, properties: [:])
    }
}
guard CGImageDestinationFinalize(destination), let preview else { throw DemoError.imageEncoding }
var gif = encodedGIF as Data
if gif.starts(with: "GIF87a".utf8) {
    gif.replaceSubrange(0..<6, with: "GIF89a".utf8)
}

let encoder = JSONEncoder()
encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
try gif.write(to: output.appendingPathComponent("modal-demo.gif"), options: .atomic)
try preview.write(to: output.appendingPathComponent("modal-demo-preview.png"), options: .atomic)
try encoder.encode(evidence).write(to: output.appendingPathComponent("verification-evidence.json"), options: .atomic)
print("Rendered \(Scene.allCases.count) verification scenes and their evidence to \(output.path)")
