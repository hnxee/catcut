import Foundation

/// A point or length on a timeline, stored as whole microseconds.
public struct MediaTime: Hashable, Comparable, Codable, Sendable {
    public var microseconds: Int64

    public static let zero = MediaTime(microseconds: 0)

    public init(microseconds: Int64) {
        self.microseconds = microseconds
    }

    public init(seconds: Double) {
        self.microseconds = Int64((seconds * 1_000_000).rounded())
    }

    public var seconds: Double { Double(microseconds) / 1_000_000 }

    /// The length of one frame at `fps`, rounded to the nearest microsecond.
    public static func frameDuration(fps: Int) -> MediaTime {
        MediaTime(microseconds: Int64((1_000_000 / Double(fps)).rounded()))
    }

    /// This time moved to the nearest frame boundary at `fps`.
    public func rounded(toFPS fps: Int) -> MediaTime {
        let frames = (Double(microseconds) * Double(fps) / 1_000_000).rounded()
        return MediaTime(microseconds: Int64((frames * 1_000_000 / Double(fps)).rounded()))
    }

    public static func < (lhs: MediaTime, rhs: MediaTime) -> Bool { lhs.microseconds < rhs.microseconds }
    public static func + (lhs: MediaTime, rhs: MediaTime) -> MediaTime { MediaTime(microseconds: lhs.microseconds + rhs.microseconds) }
    public static func - (lhs: MediaTime, rhs: MediaTime) -> MediaTime { MediaTime(microseconds: lhs.microseconds - rhs.microseconds) }
    public static func * (lhs: MediaTime, rhs: Double) -> MediaTime { MediaTime(microseconds: Int64((Double(lhs.microseconds) * rhs).rounded())) }
    public static func / (lhs: MediaTime, rhs: Double) -> MediaTime { MediaTime(microseconds: Int64((Double(lhs.microseconds) / rhs).rounded())) }

    public init(from decoder: Decoder) throws {
        microseconds = try decoder.singleValueContainer().decode(Int64.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(microseconds)
    }
}

/// A span of time: `start` included, `end` excluded.
public struct TimeRange: Hashable, Codable, Sendable {
    public var start: MediaTime
    public var duration: MediaTime

    public init(start: MediaTime, duration: MediaTime) {
        self.start = start
        self.duration = duration
    }

    public var end: MediaTime { start + duration }

    public func contains(_ t: MediaTime) -> Bool { t >= start && t < end }

    /// True only for times strictly between `start` and `end`.
    public func strictlyContains(_ t: MediaTime) -> Bool { t > start && t < end }
}
