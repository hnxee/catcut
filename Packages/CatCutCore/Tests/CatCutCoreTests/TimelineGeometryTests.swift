import Foundation
import Testing
@testable import CatCutCore

@Test func xTimeRoundTrip() {
    let g = TimelineGeometry()
    #expect(g.pointsPerSecond == 100)
    #expect(g.x(for: sec(2)) == 240)
    #expect(g.time(forX: 240) == sec(2))
}

@Test func timeNeverNegative() {
    let g = TimelineGeometry()
    #expect(g.time(forX: 0) == .zero)
}

@Test func zoomKeepsAnchor() {
    var g = TimelineGeometry()
    let anchorX = 540.0
    let before = g.time(forX: anchorX)
    g.zoom(by: 2, anchoredAt: anchorX)
    #expect(g.pointsPerSecond == 200)
    #expect(abs(g.x(for: before) - anchorX) < 0.01)
}

@Test func zoomClamped() {
    var g = TimelineGeometry()
    g.zoom(by: 1000, anchoredAt: 100)
    #expect(g.pointsPerSecond == 2000)
    g.zoom(by: 0.00001, anchoredAt: 100)
    #expect(g.pointsPerSecond == 10)
}

@Test func snapsWithinThreshold() {
    let g = TimelineGeometry()
    // 0.05 s at 100 pt/s is 5 pt away: within the default 8 pt.
    #expect(snap(sec(2.05), to: [sec(2), sec(4)], geometry: g) == sec(2))
}

@Test func snapPicksNearestTarget() {
    let g = TimelineGeometry()
    #expect(snap(sec(2.06), to: [sec(2), sec(2.1)], geometry: g) == sec(2.1))
}

@Test func doesNotSnapOutsideThreshold() {
    let g = TimelineGeometry()
    #expect(snap(sec(2.2), to: [sec(2)], geometry: g) == sec(2.2))
    #expect(snap(sec(2.2), to: [], geometry: g) == sec(2.2))
}

@Test func snapTargetsExcludeDraggedClip() {
    let p = projectWithClips(3)
    let dragged = p.mainTrack[1].id
    let targets = Set(p.snapTargets(playhead: sec(5.5), excluding: [dragged]))
    #expect(targets == [sec(0), sec(2), sec(4), sec(6), sec(5.5)])
    let all = Set(p.snapTargets(playhead: sec(5.5), excluding: []))
    #expect(all.isSuperset(of: targets))
}
