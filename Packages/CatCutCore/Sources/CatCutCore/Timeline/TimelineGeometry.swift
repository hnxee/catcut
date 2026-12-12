import Foundation

/// Converts between timeline time and horizontal position in points.
public struct TimelineGeometry: Sendable {
    public static let zoomRange: ClosedRange<Double> = 10...2000

    public var pointsPerSecond: Double = 100
    public var leadingInset: Double = 40
    /// How far the timeline is scrolled to the right, in points.
    public var scrollOffset: Double = 0

    public init() {}

    public func x(for t: MediaTime) -> Double {
        leadingInset + t.seconds * pointsPerSecond - scrollOffset
    }

    public func time(forX x: Double) -> MediaTime {
        MediaTime(seconds: max(0, unclampedSeconds(forX: x)))
    }

    /// Changes the zoom so the time under `x` stays at `x` on screen.
    public mutating func zoom(by factor: Double, anchoredAt x: Double) {
        let anchor = unclampedSeconds(forX: x)
        pointsPerSecond = min(max(pointsPerSecond * factor, Self.zoomRange.lowerBound), Self.zoomRange.upperBound)
        scrollOffset = leadingInset + anchor * pointsPerSecond - x
    }

    private func unclampedSeconds(forX x: Double) -> Double {
        (x - leadingInset + scrollOffset) / pointsPerSecond
    }
}

/// The nearest target within `thresholdPoints` of `t` on screen, or `t` itself.
public func snap(_ t: MediaTime, to targets: [MediaTime], thresholdPoints: Double = 8,
                 geometry: TimelineGeometry) -> MediaTime {
    let x = geometry.x(for: t)
    let nearest = targets.min { abs(geometry.x(for: $0) - x) < abs(geometry.x(for: $1) - x) }
    guard let nearest, abs(geometry.x(for: nearest) - x) <= thresholdPoints else { return t }
    return nearest
}

extension Project {
    /// Zero, the playhead, and the edges of main-track clips not being dragged.
    public func snapTargets(playhead: MediaTime, excluding: Set<UUID>) -> [MediaTime] {
        var targets: Set<MediaTime> = [.zero, playhead]
        for clip in mainTrack where !excluding.contains(clip.id) {
            targets.insert(clip.timelineStart)
            targets.insert(clip.timelineRange.end)
        }
        return targets.sorted()
    }
}
