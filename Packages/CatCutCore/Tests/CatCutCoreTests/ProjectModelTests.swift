import Foundation
import Testing
@testable import CatCutCore

@Test func newProjectDefaults() {
    let p = Project(name: "Prueba")
    #expect(p.canvas.aspect == .r9x16)
    #expect(p.canvas.fps == 30)
    #expect(p.canvas.background == .black)
    #expect(p.isMagnetEnabled)
    #expect(p.schemaVersion == 1)
    #expect(p.mainTrack.isEmpty)
    #expect(p.duration == .zero)
}

@Test func clipTimelineDurationAppliesSpeed() {
    var clip = Clip(assetID: UUID(), sourceRange: TimeRange(start: .zero, duration: MediaTime(seconds: 4)))
    clip.speed = 2
    #expect(clip.timelineDuration == MediaTime(seconds: 2))
}

@Test func projectRoundTripsThroughJSON() throws {
    var p = Project(name: "Viaje", now: Date(timeIntervalSince1970: 1_000_000))
    let asset = MediaAsset(kind: .video, originalPath: "/tmp/a.mov", duration: MediaTime(seconds: 5),
                           naturalSize: PixelSize(width: 1080, height: 1920), hasAudio: true)
    p.assets = [asset]
    p.mainTrack = [Clip(assetID: asset.id, sourceRange: TimeRange(start: .zero, duration: MediaTime(seconds: 5)))]
    p.canvas.background = .color(RGBA(r: 1, g: 0, b: 0, a: 1))
    let data = try Project.jsonEncoder().encode(p)
    let decoded = try Project.jsonDecoder().decode(Project.self, from: data)
    #expect(decoded == p)
}

@Test func renderSizes() {
    #expect(AspectRatio.r9x16.renderSize == PixelSize(width: 1080, height: 1920))
    #expect(AspectRatio.r1x1.renderSize == PixelSize(width: 1080, height: 1080))
    #expect(AspectRatio.r16x9.renderSize == PixelSize(width: 1920, height: 1080))
    #expect(AspectRatio.r4x5.renderSize == PixelSize(width: 1080, height: 1350))
}

@Test func durationIsEndOfLastClip() {
    var p = Project(name: "x")
    var c = Clip(assetID: UUID(), sourceRange: TimeRange(start: .zero, duration: MediaTime(seconds: 2)))
    c.timelineStart = MediaTime(seconds: 3)
    p.mainTrack = [c]
    #expect(p.duration == MediaTime(seconds: 5))
}

@Test func roundTripKeepsSubsecondDates() throws {
    let p = Project(name: "Ahora", now: Date(timeIntervalSinceReferenceDate: 812_345_678.123_456))
    let decoded = try Project.jsonDecoder().decode(Project.self, from: Project.jsonEncoder().encode(p))
    #expect(decoded == p)
}
