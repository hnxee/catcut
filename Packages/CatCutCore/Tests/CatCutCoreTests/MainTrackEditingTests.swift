import Foundation
import Testing
@testable import CatCutCore

func sec(_ s: Double) -> MediaTime { MediaTime(seconds: s) }

func videoAsset(_ seconds: Double) -> MediaAsset {
    MediaAsset(kind: .video, originalPath: "/tmp/v.mov", duration: sec(seconds),
               naturalSize: PixelSize(width: 1080, height: 1920), hasAudio: true)
}

/// A project with `count` video clips of `seconds` each on the main track.
func projectWithClips(_ count: Int, seconds: Double = 2) -> Project {
    var p = Project(name: "t")
    let clips = (0..<count).map { _ -> Clip in
        let a = videoAsset(seconds)
        p.assets.append(a)
        return p.makeClip(for: a)
    }
    p.insertClips(clips, at: 0)
    return p
}

@Test func insertPacksSequentially() {
    let p = projectWithClips(3)
    #expect(p.mainTrack.map(\.timelineStart) == [sec(0), sec(2), sec(4)])
    #expect(p.duration == sec(6))
}

@Test func deleteClosesGapWithMagnet() {
    var p = projectWithClips(3)
    let third = p.mainTrack[2].id
    p.deleteClips([p.mainTrack[1].id])
    #expect(p.mainTrack.count == 2)
    #expect(p.mainTrack[1].id == third)
    #expect(p.mainTrack[1].timelineStart == sec(2))
}

@Test func deleteLeavesGapWithoutMagnet() {
    var p = projectWithClips(3)
    p.setMagnet(false)
    p.deleteClips([p.mainTrack[1].id])
    #expect(p.mainTrack[1].timelineStart == sec(4))
}

@Test func moveReorders() {
    var p = projectWithClips(3)
    let ids = p.mainTrack.map(\.id)
    p.moveClip(ids[2], toIndex: 0)
    #expect(p.mainTrack.map(\.id) == [ids[2], ids[0], ids[1]])
    #expect(p.mainTrack.map(\.timelineStart) == [sec(0), sec(2), sec(4)])
}

@Test func enablingMagnetPacks() {
    var p = projectWithClips(3)
    p.setMagnet(false)
    p.deleteClips([p.mainTrack[0].id])
    #expect(p.mainTrack[0].timelineStart == sec(2))
    p.setMagnet(true)
    #expect(p.mainTrack.map(\.timelineStart) == [sec(0), sec(2)])
}

@Test func insertImageUsesDefaultDuration() {
    var p = Project(name: "t")
    let img = MediaAsset(kind: .image, originalPath: "/tmp/a.png", duration: nil,
                         naturalSize: PixelSize(width: 100, height: 100), hasAudio: false)
    p.assets.append(img)
    p.insertClips([p.makeClip(for: img)], at: 0)
    #expect(p.mainTrack[0].timelineDuration == sec(3))
}

@Test func clipIndexAtBoundaryPicksLater() {
    let p = projectWithClips(3)
    #expect(p.clipIndex(at: sec(2)) == 1)
    #expect(p.clipIndex(at: sec(0)) == 0)
    #expect(p.clipIndex(at: sec(6)) == nil)
}

@Test func deleteUnknownIDIsNoop() {
    var p = projectWithClips(2)
    let before = p.mainTrack
    p.deleteClips([UUID()])
    #expect(p.mainTrack == before)
}

@Test func moveWithoutMagnetPushesOverlapsRight() {
    var p = projectWithClips(2)
    p.setMagnet(false)
    // Without the magnet a move still keeps order and never overlaps.
    p.moveClip(p.mainTrack[1].id, toIndex: 0)
    let r = p.mainTrack.map(\.timelineRange)
    #expect(r[0].end <= r[1].start)
}

@Test func editsTouchModifiedAt() {
    var p = projectWithClips(1)
    let before = p.modifiedAt
    p.deleteClips([p.mainTrack[0].id])
    #expect(p.modifiedAt >= before)
}
