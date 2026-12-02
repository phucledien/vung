import SwiftUI
import Vung
import VungDesign
import VungLayout
import VungMotion
import VungSwiftUI

struct MotionView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var motion = InterruptibleMotion(start: UnitProgress(0)!, target: UnitProgress(0)!,
                                                    startedAt: 0, duration: 0)!
    @State private var running = false
    @State private var sampleNumerator = 500.0
    @State private var settleTask: Task<Void, Never>?

    var body: some View {
        ExamplePage(title: "Interruptible panel",
                    subtitle: "Reverse the panel while it moves. The new segment begins at the current position.") {
            VungCard {
                VStack(alignment: .leading, spacing: CGFloat(VungSpacing.standard.rawValue)) {
                    TimelineView(.animation(paused: !running)) { _ in
                        let sample = motion.sample(at: now) ?? motion.target
                        GeometryReader { viewport in
                            let panelWidth = viewport.size.width * 0.68
                            let range = viewport.size.width - panelWidth
                            RoundedRectangle(cornerRadius: VungDesignTokens.controlRadius)
                                .fill(VungAppearance.accent)
                                .overlay {
                                    Text("Panel").foregroundStyle(.white).font(.headline).padding(8)
                                }
                                .frame(width: panelWidth, height: viewport.size.height * 0.7)
                                .offset(x: range * sample.value, y: viewport.size.height * 0.15)
                        }
                        .background(.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: VungDesignTokens.controlRadius))
                        .frame(height: 150)
                        .clipped()
                        .accessibilityHidden(true)
                    }
                    Button(motion.target.value == 0 ? "Show panel" : "Hide panel") {
                        retarget()
                    }
                    .buttonStyle(VungButtonStyle())
                    .accessibilityIdentifier("motion-toggle")
                    Text(reduceMotion ? "Reduce Motion is on." : "Motion uses a linear timeline.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            exactLayout
        }
        .onDisappear { settleTask?.cancel(); running = false }
        .onChange(of: reduceMotion) { _, enabled in
            if enabled { setTarget(motion.target, duration: 0) }
        }
    }

    private var exactLayout: some View {
        VungCard {
            VStack(alignment: .leading, spacing: CGFloat(VungSpacing.tight.rawValue)) {
                Text("Exact layout sample").font(.title3.bold()).accessibilityAddTraits(.isHeader)
                Text("Inspect a 280 × 240 panel between two contained endpoints in a 320 × 640 viewport.")
                    .foregroundStyle(.secondary)
                Slider(value: $sampleNumerator, in: 0...Double(MotionFraction.denominator), step: 1) {
                    Text("Progress")
                }
                .accessibilityValue((sampleNumerator / Double(MotionFraction.denominator)).formatted(.percent))
                if let motion = Self.exactPanel, let progress = MotionFraction(Int64(sampleNumerator)) {
                    let frame = motion.sample(at: progress)
                    LabeledContent("Panel origin", value: "\(frame.x.logicalPoints.formatted()) × \(frame.y.logicalPoints.formatted()) pt")
                        .monospacedDigit()
                }
            }
        }
    }

    private static let exactPanel: ContainedPanelMotion? = {
        guard let viewport = IntegralRect(x: 0, y: 0, width: 320, height: 640),
              let start = IntegralRect(x: 20, y: 400, width: 280, height: 240),
              let end = IntegralRect(x: 20, y: 200, width: 280, height: 240) else { return nil }
        return ContainedPanelMotion(viewport: viewport, from: start, to: end)
    }()

    private var now: Double { ProcessInfo.processInfo.systemUptime }

    private func retarget() {
        setTarget(UnitProgress(motion.target.value == 0 ? 1 : 0)!, duration: reduceMotion ? 0 : 0.8)
    }

    private func setTarget(_ target: UnitProgress, duration: Double) {
        guard let segment = motion.retarget(to: target, at: now, fullDuration: duration) else { return }
        settleTask?.cancel()
        motion = segment
        running = segment.duration > 0
        if running {
            settleTask = Task { @MainActor in
                do {
                    try await Task.sleep(for: .seconds(segment.duration))
                    running = false
                } catch is CancellationError {
                    return
                } catch {
                    running = false
                }
            }
        }
    }
}
