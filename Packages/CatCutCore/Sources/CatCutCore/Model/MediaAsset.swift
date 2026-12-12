import Foundation

public struct PixelSize: Hashable, Codable, Sendable {
    public var width: Int
    public var height: Int

    public init(width: Int, height: Int) {
        self.width = width
        self.height = height
    }
}

public enum MediaKind: String, Codable, Sendable {
    case video, image, audio
}

/// A file the project uses. Media is referenced in place, never copied.
public struct MediaAsset: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var kind: MediaKind
    public var originalPath: String
    public var bookmark: Data?
    /// `nil` for still images.
    public var duration: MediaTime?
    public var naturalSize: PixelSize?
    public var hasAudio: Bool

    public init(id: UUID = UUID(), kind: MediaKind, originalPath: String, bookmark: Data? = nil,
                duration: MediaTime?, naturalSize: PixelSize?, hasAudio: Bool) {
        self.id = id
        self.kind = kind
        self.originalPath = originalPath
        self.bookmark = bookmark
        self.duration = duration
        self.naturalSize = naturalSize
        self.hasAudio = hasAudio
    }
}
