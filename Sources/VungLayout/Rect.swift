/// A finite Double rectangle in logical points. Not real-number proof arithmetic.
public struct Rect: Equatable, Sendable {
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double

    public init?(x: Double, y: Double, width: Double, height: Double) {
        guard [x, y, width, height, x + width, y + height].allSatisfy(\.isFinite),
              width >= 0, height >= 0 else { return nil }
        self.x = x; self.y = y; self.width = width; self.height = height
    }

    public func contains(_ other: Rect) -> Bool {
        other.x >= x && other.y >= y &&
        other.x + other.width <= x + width && other.y + other.height <= y + height
    }
}
