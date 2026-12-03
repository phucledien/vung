import AppKit
import Foundation
import ImageIO
import UniformTypeIdentifiers

enum Scene: String, CaseIterable {
    case overview, logic, layout, flow, motion

    var label: String {
        self == .layout ? "UI / Layout" : rawValue.capitalized
    }

    var png: String {
        self == .overview ? "modal-demo-preview.png" : "example-\(rawValue).png"
    }

    var hold: Double {
        self == .overview ? 2.8 : 4.8
    }
}

let width = 1120
let height = 580
let ink: UInt32 = 0xF1F8F1
let muted: UInt32 = 0xB4C8BB
let green: UInt32 = 0x9FEBC0
let amber: UInt32 = 0xF3D9A1
let red: UInt32 = 0xFFAFA0
let blue: UInt32 = 0xA5DCE9
let panel: UInt32 = 0x162B23
let stroke: UInt32 = 0x527667

func color(_ hex: UInt32) -> NSColor {
    NSColor(srgbRed: Double((hex >> 16) & 255) / 255,
            green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255, alpha: 1)
}

func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ fill: UInt32, radius: Double = 12) {
    let rect = NSRect(x: x, y: Double(height) - y - h, width: w, height: h)
    color(fill).setFill()
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
}

func text(_ value: String, _ x: Double, _ y: Double, size: Double = 18, fill: UInt32 = ink,
          weight: NSFont.Weight = .regular, mono: Bool = false, centered: Bool = false) {
    let font = mono ? NSFont.monospacedSystemFont(ofSize: size, weight: weight)
                    : NSFont.systemFont(ofSize: size, weight: weight)
    let line = NSAttributedString(string: value, attributes: [.font: font, .foregroundColor: color(fill)])
    let bounds = line.size()
    line.draw(at: NSPoint(x: x - (centered ? bounds.width / 2 : 0), y: Double(height) - y - bounds.height))
}

func line(_ points: [(Double, Double)], _ fill: UInt32 = stroke, dashed: Bool = false, weight: Double = 2) {
    let path = NSBezierPath()
    path.lineWidth = weight
    path.lineCapStyle = .round
    path.lineJoinStyle = .round
    for (index, point) in points.enumerated() {
        let position = NSPoint(x: point.0, y: Double(height) - point.1)
        if index == 0 { path.move(to: position) } else { path.line(to: position) }
    }
    if dashed { path.setLineDash([6, 7], count: 2, phase: 0) }
    color(fill).setStroke()
    path.stroke()
}

func arrow(_ x: Double, _ y: Double, _ end: Double, _ fill: UInt32 = green) {
    line([(x, y), (end, y)], fill)
    line([(end - 8, y - 6), (end, y), (end - 8, y + 6)], fill)
}

func pill(_ label: String, x: Double, y: Double, width: Double, accent: UInt32) {
    box(x, y, width, 34, 0x263F34, radius: 8)
    text(label, x + width / 2, y + 8, size: 14, fill: accent, weight: .semibold, mono: true, centered: true)
}

func header(_ title: String, _ summary: String, status: String, accent: UInt32) {
    text("vung.  /  VERIFICATION EXAMPLES", 38, 22, size: 15, fill: green, weight: .semibold, mono: true)
    text(title, 38, 53, size: 42, weight: .semibold)
    text(summary, 40, 112, size: 22, fill: muted)
    pill(status, x: 847, y: 66, width: 235, accent: accent)
}

func footer(_ note: String, _ scene: Scene) {
    line([(38, 522), (1082, 522)], stroke)
    text(note, 40, 541, size: 17, fill: muted)
    text(scene == .overview ? "MODAL MODEL" : scene.label.uppercased(), 1000, 542,
         size: 14, fill: green, mono: true, centered: true)
}

func overview() {
    header("Four ways to check one model", "Follow an interruptible modal through the Vung verification layer.",
           status: "MODEL + LAWS", accent: green)
    let questions = ["Can a bad state be reached?", "Does the panel fit?", "When is the route active?", "Does reversal jump?"]
    let accents = [green, blue, amber, 0xC5B5F3]
    for (index, scene) in Scene.allCases.dropFirst().enumerated() {
        let x = 38 + Double(index) * 265
        let accent = accents[index]
        box(x, 183, 247, 277, panel, radius: 18)
        text(scene.label, x + 20, 344, size: 26, weight: .semibold)
        text(questions[index], x + 20, 394, size: 16, fill: muted)
        switch scene {
        case .logic:
            arrow(x + 76, 258, x + 172, accent)
            line([(x + 125, 258), (x + 125, 304)], accent)
            for point in [(x + 63, 258.0), (x + 185, 258.0), (x + 125, 305.0)] {
                box(point.0 - 13, point.1 - 13, 26, 26, accent, radius: 13)
            }
        case .layout:
            box(x + 85, 209, 78, 117, 0x395869)
            box(x + 95, 266, 58, 44, accent, radius: 6)
        case .flow:
            for offset in [28.0, 101, 174] { box(x + offset, 236, 45, 68, 0x3D4D36, radius: 7) }
            box(x + 107, 273, 33, 22, accent, radius: 4)
            arrow(x + 78, 269, x + 96, accent)
            arrow(x + 151, 269, x + 169, accent)
        case .motion:
            line([(x + 45, 224), (x + 45, 316), (x + 202, 316)])
            for point in [(x + 73, 298.0), (x + 124, 264.0), (x + 174, 264.0)] {
                line([(point.0, 316), point], accent, dashed: true)
                box(point.0 - 7, point.1 - 7, 14, 14, accent, radius: 7)
            }
        case .overview:
            break
        }
    }
    footer("One exhaustive state check and three sampled checks.", .overview)
}

func logic(_ evidence: DemoEvidence) {
    header("Logic · Can we reach an invalid state?", "The same dismiss event leads to different states after one edge changes.",
           status: "FINITE EXPLORATION", accent: green)
    box(38, 166, 1044, 340, panel, radius: 18)
    let witness = evidence.counterexample
    let centers = [156.0, 410, 665, 920]
    for (index, action) in witness.actions.enumerated() {
        let start = centers[index] + 86
        let end = centers[index + 1] - 92
        text(action, (start + end) / 2, 242, size: 15, fill: muted, mono: true, centered: true)
        arrow(start, 278, end)
    }
    line([(665, 307), (665, 402), (831, 402)], red, dashed: true)
    arrow(810, 402, 831, red)
    for (index, state) in witness.before.enumerated() {
        let x = centers[index]
        box(x - 86, 253, 172, 54, 0x284636, radius: 8)
        text(state, x, 267, size: 20, weight: .medium, mono: true, centered: true)
    }
    box(834, 375, 172, 54, 0x492E28, radius: 8)
    text(witness.after.last ?? "", 920, 389, size: 20, fill: red, weight: .medium, mono: true, centered: true)
    text("injected dismiss", 740, 365, size: 14, fill: red, mono: true, centered: true)
    pill(evidence.logic.status, x: 831, y: 192, width: 178, accent: green)
    pill(witness.status, x: 831, y: 442, width: 178, accent: red)
    text(evidence.logic.law, 68, 197, size: 17, fill: muted, mono: true)
    text("\(evidence.logic.reachableStates) reachable states and \(evidence.logic.checkedEdges) edges checked in the original graph.", 69, 455, size: 18, fill: muted)
    footer("Replay the witness: \(witness.actions.joined(separator: " → ")).", .logic)
}

func layout(_ evidence: DemoEvidence.Layout) {
    let shift = Int(evidence.shiftedX - evidence.panel.x)
    header("UI / Layout · Does the panel fit?", "Same viewport. Same panel size. Move the panel \(shift) points to the right.",
           status: "SAMPLED GEOMETRY", accent: blue)
    let scale = 0.43
    let visible = evidence.panel
    for (index, panelX) in [visible.x, evidence.shiftedX].enumerated() {
        let shifted = index == 1
        let cardX = 38 + Double(index) * 530
        let viewportX = cardX + 45
        let edge = viewportX + evidence.viewportWidth * scale
        let top = 208.0
        let panelY = top + visible.y * scale
        box(cardX, 166, 514, 340, panel, radius: 18)
        box(viewportX - 2, top - 2, evidence.viewportWidth * scale + 4, evidence.viewportHeight * scale + 4, stroke, radius: 11)
        box(viewportX, top, evidence.viewportWidth * scale, evidence.viewportHeight * scale, 0x29453B, radius: 9)
        box(viewportX + panelX * scale, panelY, visible.width * scale, visible.height * scale,
            shifted ? 0x9D625A : 0x70C39E, radius: 4)
        line([(edge, top - 6), (edge, top + evidence.viewportHeight * scale + 6)], shifted ? red : blue, dashed: true)
        if shifted {
            line([(edge + 1, panelY + 108), (edge + evidence.overflow * scale, panelY + 108)], red, weight: 3)
            line([(edge + 5, panelY + 104), (cardX + 220, panelY + 104), (cardX + 234, panelY + 91)], red)
        }
        let detail = cardX + 234
        text(shifted ? "Shifted right" : "Original panel", detail, 239, size: 29, weight: .semibold)
        text("Right edge at \(Int(panelX + visible.width)) pt", detail, 293, size: 18, fill: muted)
        text(shifted ? "\(Int(evidence.overflow)) pt outside" : "Fits inside", detail, 348,
             size: 24, fill: shifted ? red : green, weight: .semibold)
        text("\(Int(evidence.viewportWidth)) × \(Int(evidence.viewportHeight)) pt viewport", detail, 424, size: 16, fill: muted)
    }
    footer("\(evidence.checkedSamples) baseline rectangles checked; the shifted example fails the same containment check.", .layout)
}

func flow(_ evidence: DemoEvidence) {
    header("Flow · When is the modal route active?", "The route remains active while the modal reverses and clears after it closes.",
           status: evidence.flow.status, accent: amber)
    box(38, 166, 1044, 340, panel, radius: 18)
    let examples = [evidence.trace[0], evidence.trace[2], evidence.trace[3], evidence.trace[8]]
    let captions = ["Before opening", "Opening", "Reversing", "After closing"]
    for (index, sample) in examples.enumerated() {
        let x = 168 + Double(index) * 260
        let active = sample.route != "none"
        box(x - 69, 216, 138, 155, 0x3C594A, radius: 11)
        box(x - 64, 221, 128, 145, 0x203C30, radius: 8)
        for row in 0..<3 { box(x - 45, 245 + Double(row) * 16, 90 - Double(row) * 15, 5, stroke, radius: 2.5) }
        if active {
            box(x - 52, 293, 104, 58, 0xD3ECDD, radius: 7)
            box(x - 16, 303, 32, 4, 0x65937A, radius: 2)
            text("Modal", x, 320, size: 15, fill: 0x234534, weight: .semibold, centered: true)
        }
        if index < examples.count - 1 { arrow(x + 92, 291, x + 167, amber) }
        text(captions[index], x, 390, size: 20, weight: .semibold, centered: true)
        text("route = \(sample.route)", x, 423, size: 16, fill: active ? green : muted, mono: true, centered: true)
        text(sample.state, x, 455, size: 14, fill: muted, mono: true, centered: true)
    }
    footer("Four snapshots from one runtime trace. All \(evidence.flow.checkedSamples) route observations matched.", .flow)
}

func motion(_ evidence: DemoEvidence) {
    header("Motion · Does reversal jump?", "The dismiss and present events preserve the same halfway progress sample.",
           status: evidence.motion.status, accent: amber)
    box(38, 166, 1044, 340, panel, radius: 18)
    let samples = Array(evidence.trace[1...5])
    let accent: UInt32 = 0xC5B5F3
    let base = 415.0
    let plotHeight = 169.0
    let half = base - plotHeight / 2
    text("PROGRESS", 70, 191, size: 13, fill: muted, weight: .medium, mono: true)
    box(350, half - 20, 468, 40, 0x3A3C50, radius: 9)
    for value in [0.0, 0.5, 1] {
        let y = base - plotHeight * value
        text(String(value), 75, y - 11, size: 16, fill: muted, mono: true)
        line([(130, y), (1020, y)], stroke)
    }
    for (index, sample) in samples.enumerated() {
        let x = 214 + Double(index) * 185
        let y = base - plotHeight * sample.progress
        if y < base { line([(x, base), (x, y)], accent, dashed: true) }
        box(x - 9, y - 9, 18, 18, accent, radius: 9)
        text(sample.action.capitalized, x, 444, size: 18, weight: .medium, centered: true)
        text(sample.state, x, 475, size: 14, fill: muted, mono: true, centered: true)
    }
    text("0.5 held across both reversals", 584, 267, size: 19, fill: accent, weight: .medium, centered: true)
    line([(399, 302), (399, 295), (769, 295), (769, 302)], accent)
    footer("Dots mark action samples. This check covers discrete progress.", .motion)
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
    switch scene {
    case .overview: overview()
    case .logic: logic(evidence)
    case .layout: layout(evidence.layout)
    case .flow: flow(evidence)
    case .motion: motion(evidence)
    }
    guard let image = bitmap.cgImage else { throw DemoError.imageEncoding }
    return image
}

if CommandLine.arguments.dropFirst().first == "quick-start" {
    try renderQuickStart(Array(CommandLine.arguments.dropFirst(2)))
    exit(0)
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
for scene in Scene.allCases {
    let frame = try render(scene, evidence: evidence)
    CGImageDestinationAddImage(destination, frame, [
        kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: scene.hold],
    ] as CFDictionary)
    guard let png = NSBitmapImageRep(cgImage: frame).representation(using: .png, properties: [:]) else {
        throw DemoError.imageEncoding
    }
    try png.write(to: output.appendingPathComponent(scene.png), options: .atomic)
}
guard CGImageDestinationFinalize(destination) else { throw DemoError.imageEncoding }
var gif = encodedGIF as Data
if gif.starts(with: "GIF87a".utf8) {
    gif.replaceSubrange(0..<6, with: "GIF89a".utf8)
}

let encoder = JSONEncoder()
encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
try gif.write(to: output.appendingPathComponent("modal-demo.gif"), options: .atomic)
try encoder.encode(evidence).write(to: output.appendingPathComponent("verification-evidence.json"), options: .atomic)
print("Rendered \(Scene.allCases.count) verification illustrations as PNGs and an animated GIF.")
