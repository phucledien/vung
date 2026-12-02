import VungLayout
import VungMotion

public struct ContainedPanelMotion: Sendable {
    public struct Sample: Sendable {
        public let x: ExactMotionSample
        public let y: ExactMotionSample
        public let width: Int64
        public let height: Int64
    }

    public let viewport: IntegralRect
    public let start: IntegralRect
    public let end: IntegralRect

    public init?(viewport: IntegralRect, from start: IntegralRect, to end: IntegralRect) {
        let endpointRange = -ExactLinearMotion.endpointLimit...ExactLinearMotion.endpointLimit
        guard start.width == end.width, start.height == end.height,
              viewport.contains(start), viewport.contains(end),
              [start.x, start.y, end.x, end.y].allSatisfy(endpointRange.contains) else { return nil }
        self.viewport = viewport
        self.start = start
        self.end = end
    }

    public func sample(at progress: MotionFraction) -> Sample {
        Sample(x: ExactLinearMotion.sample(from: start.x, to: end.x, at: progress)!,
               y: ExactLinearMotion.sample(from: start.y, to: end.y, at: progress)!,
               width: start.width, height: start.height)
    }
}
