import Foundation

/// A piece of a media asset placed on the timeline.
public struct Clip: Identifiable, Hashable, Codable, Sendable {
    public static let defaultImageDuration = MediaTime(seconds: 3)

    public let id: UUID
    public var assetID: UUID
    /// The part of the source media this clip plays.
    public var sourceRange: TimeRange
    public var timelineStart: MediaTime
    public var speed: Double = 1
    public var volume: Double = 1
    public var isMuted = false

    public init(id: UUID = UUID(), assetID: UUID, sourceRange: TimeRange, timelineStart: MediaTime = .zero) {
        self.id = id
        self.assetID = assetID
        self.sourceRange = sourceRange
        self.timelineStart = timelineStart
    }

    public var timelineDuration: MediaTime { sourceRange.duration / speed }

    public var timelineRange: TimeRange { TimeRange(start: timelineStart, duration: timelineDuration) }
}
