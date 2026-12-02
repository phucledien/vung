public struct InterruptibleMotion: Equatable, Sendable {
    public let start: UnitProgress
    public let target: UnitProgress
    public let startedAt: Double
    public let duration: Double

    public init?(start: UnitProgress, target: UnitProgress, startedAt: Double, duration: Double) {
        guard startedAt.isFinite, duration.isFinite, duration >= 0 else { return nil }
        self.start = start
        self.target = target
        self.startedAt = startedAt
        self.duration = duration
    }

    public func sample(at timestamp: Double) -> UnitProgress? {
        guard timestamp.isFinite else { return nil }
        if duration == 0 { return target }
        if timestamp <= startedAt { return start }
        let elapsed = timestamp - startedAt
        if elapsed >= duration { return target }
        guard let time = UnitProgress(elapsed / duration),
              let progress = LinearMotion.sample(from: start.value, to: target.value, at: time) else { return nil }
        return UnitProgress(progress)
    }

    public func retarget(to target: UnitProgress, at timestamp: Double, fullDuration: Double) -> Self? {
        guard fullDuration.isFinite, fullDuration >= 0, let progress = sample(at: timestamp) else { return nil }
        return Self(start: progress, target: target, startedAt: timestamp,
                    duration: fullDuration * abs(target.value - progress.value))
    }

    public func finished(at timestamp: Double) -> Bool {
        timestamp.isFinite && (duration == 0 || timestamp - startedAt >= duration)
    }
}
