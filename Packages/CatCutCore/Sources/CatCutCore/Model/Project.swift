import Foundation

public enum AspectRatio: String, Codable, CaseIterable, Sendable {
    case r9x16, r1x1, r16x9, r4x5

    /// Canvas size at 1080p.
    public var renderSize: PixelSize {
        switch self {
        case .r9x16: PixelSize(width: 1080, height: 1920)
        case .r1x1: PixelSize(width: 1080, height: 1080)
        case .r16x9: PixelSize(width: 1920, height: 1080)
        case .r4x5: PixelSize(width: 1080, height: 1350)
        }
    }
}

public struct RGBA: Hashable, Codable, Sendable {
    public var r, g, b, a: Double

    public init(r: Double, g: Double, b: Double, a: Double) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }
}

public enum Background: Hashable, Codable, Sendable {
    case black
    case color(RGBA)
    case blur
}

public struct Canvas: Hashable, Codable, Sendable {
    public var aspect: AspectRatio = .r9x16
    public var fps: Int = 30
    public var background: Background = .black

    public init(aspect: AspectRatio = .r9x16, fps: Int = 30, background: Background = .black) {
        self.aspect = aspect
        self.fps = fps
        self.background = background
    }
}

public struct Project: Identifiable, Hashable, Codable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public let id: UUID
    public var name: String
    public var createdAt: Date
    public var modifiedAt: Date
    public var canvas: Canvas
    public var assets: [MediaAsset]
    public var mainTrack: [Clip]
    public var isMagnetEnabled: Bool = true

    public init(id: UUID = UUID(), name: String, canvas: Canvas = Canvas(), now: Date = .now) {
        self.schemaVersion = Project.currentSchemaVersion
        self.id = id
        self.name = name
        self.createdAt = now
        self.modifiedAt = now
        self.canvas = canvas
        self.assets = []
        self.mainTrack = []
    }

    /// The end of the last clip on the main track.
    public var duration: MediaTime {
        mainTrack.map(\.timelineRange.end).max() ?? .zero
    }

    public func asset(_ id: UUID) -> MediaAsset? {
        assets.first { $0.id == id }
    }

    public static func jsonEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        // Default strategy stores the exact Double, so dates survive a round trip unchanged.
        encoder.dateEncodingStrategy = .deferredToDate
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }

    public static func jsonDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .deferredToDate
        return decoder
    }
}
