import AppKit
import Foundation
import ImageIO
import UniformTypeIdentifiers
import VungModalExample
import VungRuntime

struct Sample: Encodable {
    let action: String
    let state: String
    let progress: Double
    let route: String
    let interactive: Bool
    let panel: [Double]
}

let output = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "assets")
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
var machine = Machine(model: try ModalExample.model())
func snapshot(_ action: String, state: ModalState) -> Sample {
    let panel = ModalExample.panel(state)!
    return Sample(action: action, state: state.rawValue,
                  progress: ModalExample.progress(state)!.value,
                  route: ModalExample.route(state).destination == nil ? "none" : "modal",
                  interactive: ModalExample.canInteract(state),
                  panel: [panel.x, panel.y, panel.width, panel.height])
}
var samples = [snapshot("initial", state: machine.state)]
for action in [ModalAction.present, .tick, .dismiss, .present, .tick, .dismiss, .tick, .tick] {
    let state = try machine.send(action)
    samples.append(snapshot(action.rawValue, state: state))
}
let encoder = JSONEncoder()
encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
try encoder.encode(samples).write(to: output.appendingPathComponent("modal-trace.json"))

let width = 1100
let height = 620
func color(_ hex: UInt32) -> NSColor {
    NSColor(srgbRed: Double((hex >> 16) & 255) / 255,
            green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255, alpha: 1)
}
func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> NSRect {
    NSRect(x: x, y: Double(height) - y - h, width: w, height: h)
}
func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ fill: UInt32, radius: Double = 12) {
    color(fill).setFill()
    NSBezierPath(roundedRect: rect(x, y, w, h), xRadius: radius, yRadius: radius).fill()
}
func text(_ string: String, _ x: Double, _ y: Double, size: Double = 16,
          fill: UInt32 = 0xDBEDE0, weight: NSFont.Weight = .regular, mono: Bool = false) {
    let font = mono ? NSFont.monospacedSystemFont(ofSize: size, weight: weight)
                    : NSFont.systemFont(ofSize: size, weight: weight)
    let value = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color(fill)])
    value.draw(at: NSPoint(x: x, y: Double(height) - y - value.size().height))
}

@MainActor func render(_ sample: Sample, index: Int, frameCount: Int) -> CGImage {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                                 bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                 isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    box(0, 0, Double(width), Double(height), 0x101F1C, radius: 0)
    text("vung.", 40, 27, size: 36, weight: .bold)
    text("THE MODAL WALKTHROUGH", 182, 42, size: 13, fill: 0x87B29B, weight: .semibold)
    box(868, 32, 191, 32, 0x254A37, radius: 16)
    text("EXECUTABLE MODEL", 884, 40, size: 12, fill: 0xA8E8BF, weight: .semibold)

    text("One model. Every step.", 40, 104, size: 32, weight: .semibold)
    text("Present, interrupt, reverse, dismiss.", 40, 151, size: 18, fill: 0x9BB8A8)
    box(40, 207, 467, 281, 0x1B3228, radius: 18)
    text("CURRENT STATE", 64, 232, size: 12, fill: 0x94B7A2, weight: .semibold)
    text(sample.state, 64, 260, size: 35, fill: 0xBEF4D0, weight: .medium, mono: true)
    text("action", 64, 329, size: 15, fill: 0x94B7A2)
    text(sample.action, 230, 329, size: 16, weight: .medium, mono: true)
    text("route", 64, 365, size: 15, fill: 0x94B7A2)
    text(sample.route, 230, 365, size: 16, weight: .medium, mono: true)
    text("panel interaction", 64, 401, size: 15, fill: 0x94B7A2)
    text(sample.interactive ? "enabled" : "disabled", 230, 401, size: 16,
         fill: sample.interactive ? 0x9BE7B6 : 0xC4C7AF, mono: true)
    box(64, 451, 416, 5, 0x34513F, radius: 2)
    if sample.progress > 0 { box(64, 451, 416 * sample.progress, 5, 0x83D9A4, radius: 2) }

    text("TRACE", 40, 516, size: 12, fill: 0x94B7A2, weight: .semibold)
    for item in 0..<frameCount {
        box(104 + Double(item) * 30, 518, 10, 10, item == index ? 0xA0F2BC : 0x36513F, radius: 5)
    }
    text("\(index + 1) / \(frameCount)", 418, 512, size: 14, fill: 0x94B7A2, mono: true)

    let scale = 0.65
    let vx = 651.0
    let vy = 117.0
    text("MODEL VIEWPORT  ·  320 × 640", 609, 85, size: 13, fill: 0x94B7A2, weight: .semibold)
    box(vx - 10, vy - 10, 228, 436, 0x47634F, radius: 23)
    box(vx, vy, 208, 416, 0xE7EDE2, radius: 15)
    text("Your application", vx + 20, vy + 34, size: 18, fill: 0x344C3B, weight: .semibold)
    for row in 0..<3 { box(vx + 20, vy + 80 + Double(row) * 30, 168 - Double(row) * 24, 10, 0xCDD9CA, radius: 5) }
    if sample.route == "modal" {
        let p = sample.panel
        let px = vx + p[0] * scale
        let py = vy + p[1] * scale
        box(px, py, p[2] * scale, p[3] * scale, 0x2F6248, radius: 12)
        box(px + 74, py + 12, 34, 4, 0x7DAB8C, radius: 2)
        text("Hello, Vung.", px + 18, py + 39, size: 20, fill: 0xF0F8EB, weight: .semibold)
        text("progress \(sample.progress)", px + 18, py + 73, size: 13, fill: 0xB5D7BB, mono: true)
        box(px + 18, py + 108, 146, 30, sample.interactive ? 0xBDF1C8 : 0x56785D, radius: 7)
        text("Dismiss", px + 63, py + 115, size: 13,
             fill: sample.interactive ? 0x244A32 : 0xCAD9C9, weight: .medium)
    }
    text("p = \(sample.progress)", 895, 310, size: 18, fill: 0xA3D7B4, mono: true)
    text("0 / 0.5 / 1", 895, 344, size: 12, fill: 0x8FAF9B, mono: true)
    text("Model illustration · discrete samples · manual ticks", 40, 576,
         size: 13, fill: 0x8FAF9B)
    NSGraphicsContext.restoreGraphicsState()
    return bitmap.cgImage!
}

let encodedGIF = NSMutableData()
let destination = CGImageDestinationCreateWithData(encodedGIF as CFMutableData,
                                                  UTType.gif.identifier as CFString, samples.count, nil)!
CGImageDestinationSetProperties(destination, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
for (index, sample) in samples.enumerated() {
    let frame = render(sample, index: index, frameCount: samples.count)
    CGImageDestinationAddImage(destination, frame,
                              [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: index == 0 || index == samples.count - 1 ? 1.8 : 1.1]] as CFDictionary)
    if sample.interactive {
        let png = NSBitmapImageRep(cgImage: frame).representation(using: .png, properties: [:])!
        try png.write(to: output.appendingPathComponent("modal-demo-preview.png"))
    }
}
guard CGImageDestinationFinalize(destination) else { fatalError("GIF encoding failed") }
var gif = encodedGIF as Data
if gif.starts(with: "GIF87a".utf8) {
    gif.replaceSubrange(0..<6, with: "GIF89a".utf8)
}
try gif.write(to: output.appendingPathComponent("modal-demo.gif"), options: .atomic)
print("Rendered \(samples.count) model-driven GIF frames and a static preview into \(output.path)")
