import Foundation
import Testing
@testable import CatCutCore

let oneFrame30 = MediaTime.frameDuration(fps: 30)

@Test func splitMiddle() throws {
    var p = projectWithClips(1, seconds: 4)
    let newID = p.split(at: sec(1.5))
    try #require(newID != nil)
    #expect(p.mainTrack.count == 2)
    #expect(p.mainTrack[0].timelineDuration == sec(1.5))
    #expect(p.mainTrack[1].timelineDuration == sec(2.5))
    #expect(p.mainTrack[1].id == newID)
    #expect(p.mainTrack[1].sourceRange.start == sec(1.5))
    #expect(p.mainTrack[1].timelineStart == sec(1.5))
}

@Test func splitRespectsSpeed() throws {
    var p = projectWithClips(1, seconds: 4)
    p.mainTrack[0].speed = 2
    p.normalizeMainTrack()
    let newID = p.split(at: sec(1))
    try #require(newID != nil)
    #expect(p.mainTrack[1].sourceRange.start == sec(2))
    #expect(p.mainTrack[1].speed == 2)
    #expect(p.duration == sec(2))
}

@Test func splitKeepsVolumeAndMute() throws {
    var p = projectWithClips(1, seconds: 4)
    p.mainTrack[0].volume = 0.5
    p.mainTrack[0].isMuted = true
    let newID = p.split(at: sec(2))
    try #require(newID != nil)
    #expect(p.mainTrack[1].volume == 0.5)
    #expect(p.mainTrack[1].isMuted)
}

@Test func splitAtBoundaryIsNoop() {
    var p = projectWithClips(2)
    #expect(p.split(at: sec(2)) == nil)
    #expect(p.mainTrack.count == 2)
}

@Test func splitWithinOneFrameOfEdgeIsNoop() {
    var p = projectWithClips(1, seconds: 4)
    #expect(p.split(at: sec(0.02)) == nil)
    #expect(p.split(at: sec(3.99)) == nil)
    #expect(p.mainTrack.count == 1)
}

@Test func splitEmptyProjectIsNoop() {
    var p = Project(name: "vacío")
    #expect(p.split(at: sec(1)) == nil)
}

@Test func splitBeyondEndIsNoop() {
    var p = projectWithClips(1)
    #expect(p.split(at: sec(10)) == nil)
    #expect(p.mainTrack.count == 1)
}

@Test func trimTrailingClampsToSource() {
    var p = projectWithClips(1, seconds: 2)
    p.trim(p.mainTrack[0].id, edge: .trailing, toTimelineTime: sec(10))
    #expect(p.mainTrack[0].timelineDuration == sec(2))
}

@Test func trimTrailingShortens() {
    var p = projectWithClips(2, seconds: 2)
    p.trim(p.mainTrack[0].id, edge: .trailing, toTimelineTime: sec(1.5))
    #expect(p.mainTrack[0].timelineDuration == sec(1.5))
    #expect(p.mainTrack[1].timelineStart == sec(1.5))
}

@Test func trimLeadingShortensAndMovesSource() {
    var p = projectWithClips(1, seconds: 4)
    p.trim(p.mainTrack[0].id, edge: .leading, toTimelineTime: sec(1))
    #expect(p.mainTrack[0].sourceRange.start == sec(1))
    #expect(p.mainTrack[0].timelineDuration == sec(3))
    #expect(p.mainTrack[0].timelineStart == .zero)
}

@Test func trimLeadingCannotGoBeforeSourceStart() {
    var p = projectWithClips(2, seconds: 2)
    // Second clip already starts at its source start, so it cannot be lengthened at the front.
    p.trim(p.mainTrack[1].id, edge: .leading, toTimelineTime: sec(0.5))
    #expect(p.mainTrack[1].sourceRange.start == .zero)
    #expect(p.mainTrack[1].timelineDuration == sec(2))
}

@Test func trimLeadingNeverBelowOneFrame() {
    var p = projectWithClips(1, seconds: 2)
    p.trim(p.mainTrack[0].id, edge: .leading, toTimelineTime: sec(5))
    #expect(p.mainTrack[0].timelineDuration == oneFrame30)
}

@Test func trimTrailingNeverBelowOneFrame() {
    var p = projectWithClips(1, seconds: 2)
    p.trim(p.mainTrack[0].id, edge: .trailing, toTimelineTime: .zero)
    #expect(p.mainTrack[0].timelineDuration == oneFrame30)
}

@Test func trimImageCanExtend() {
    var p = Project(name: "t")
    let img = MediaAsset(kind: .image, originalPath: "/tmp/a.png", duration: nil,
                         naturalSize: PixelSize(width: 10, height: 10), hasAudio: false)
    p.assets.append(img)
    p.insertClips([p.makeClip(for: img)], at: 0)
    p.trim(p.mainTrack[0].id, edge: .trailing, toTimelineTime: sec(10))
    #expect(p.mainTrack[0].timelineDuration == sec(10))
}

@Test func trimUnknownClipIsNoop() {
    var p = projectWithClips(1)
    let before = p.mainTrack
    p.trim(UUID(), edge: .trailing, toTimelineTime: sec(1))
    #expect(p.mainTrack == before)
}

@Test func deleteLeftOfPlayhead() {
    var p = projectWithClips(1, seconds: 4)
    p.deleteLeftOfPlayhead(sec(1))
    #expect(p.mainTrack[0].timelineDuration == sec(3))
    #expect(p.mainTrack[0].timelineStart == .zero)
    #expect(p.mainTrack[0].sourceRange.start == sec(1))
}

@Test func deleteRightOfPlayhead() {
    var p = projectWithClips(2, seconds: 4)
    p.deleteRightOfPlayhead(sec(1))
    #expect(p.mainTrack[0].timelineDuration == sec(1))
    #expect(p.mainTrack[1].timelineStart == sec(1))
}

@Test func deleteLeftAtBoundaryIsNoop() {
    var p = projectWithClips(2)
    let before = p.mainTrack
    p.deleteLeftOfPlayhead(sec(2))
    #expect(p.mainTrack == before)
}

/// Deterministic generator so the random edit sequence is the same on every run.
struct SplitMix64: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

@Test(arguments: [true, false])
func noClipEverHasZeroDuration(magnet: Bool) {
    var rng = SplitMix64(state: 42)
    var p = projectWithClips(4, seconds: 3)
    p.setMagnet(magnet)
    for _ in 0..<200 {
        let t = MediaTime(microseconds: Int64.random(in: -1_000_000...14_000_000, using: &rng))
        let id = p.mainTrack.randomElement(using: &rng)?.id
        switch Int.random(in: 0..<6, using: &rng) {
        case 0: p.split(at: t)
        case 1: if let id { p.trim(id, edge: .leading, toTimelineTime: t) }
        case 2: if let id { p.trim(id, edge: .trailing, toTimelineTime: t) }
        case 3: if let id, p.mainTrack.count > 1 { p.deleteClips([id]) }
        case 4: if let id { p.moveClip(id, toIndex: Int.random(in: 0...p.mainTrack.count, using: &rng)) }
        default: p.deleteLeftOfPlayhead(t)
        }
        for c in p.mainTrack {
            #expect(c.timelineDuration >= oneFrame30)
            #expect(c.sourceRange.start >= .zero)
        }
        for (a, b) in zip(p.mainTrack, p.mainTrack.dropFirst()) {
            #expect(a.timelineRange.end <= b.timelineStart)
        }
    }
}
