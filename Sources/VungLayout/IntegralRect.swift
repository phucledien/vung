public struct IntegralRect: Equatable, Sendable {
    public let x: Int64
    public let y: Int64
    public let width: Int64
    public let height: Int64
    public let maxX: Int64
    public let maxY: Int64

    public init?(x: Int64, y: Int64, width: Int64, height: Int64) {
        guard width >= 0, height >= 0 else { return nil }
        let (maxX, xOverflow) = x.addingReportingOverflow(width)
        let (maxY, yOverflow) = y.addingReportingOverflow(height)
        guard !xOverflow, !yOverflow else { return nil }
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        self.maxX = maxX
        self.maxY = maxY
    }

    public func contains(_ rectangle: Self) -> Bool {
        x <= rectangle.x && y <= rectangle.y && rectangle.maxX <= maxX && rectangle.maxY <= maxY
    }
}
