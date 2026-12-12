import Foundation
import Testing
@testable import CatCutCore

@Test func secondsRoundTrip() {
    #expect(MediaTime(seconds: 1.5).microseconds == 1_500_000)
    #expect(MediaTime(microseconds: 2_250_000).seconds == 2.25)
}

@Test func roundsToFrame30() {
    #expect(MediaTime(seconds: 0.06).rounded(toFPS: 30) == MediaTime(microseconds: 66_667))
}

@Test func frameDuration60() {
    #expect(MediaTime.frameDuration(fps: 60) == MediaTime(microseconds: 16_667))
}

@Test func arithmetic() {
    let a = MediaTime(seconds: 3), b = MediaTime(seconds: 1)
    #expect(a + b == MediaTime(seconds: 4))
    #expect(a - b == MediaTime(seconds: 2))
    #expect(a * 2 == MediaTime(seconds: 6))
    #expect(a / 2 == MediaTime(seconds: 1.5))
    #expect(b < a)
}

@Test func rangeContainsIsHalfOpen() {
    let r = TimeRange(start: .zero, duration: MediaTime(seconds: 2))
    #expect(r.contains(.zero))
    #expect(!r.contains(MediaTime(seconds: 2)))
    #expect(!r.strictlyContains(.zero))
    #expect(r.strictlyContains(MediaTime(seconds: 1)))
    #expect(r.end == MediaTime(seconds: 2))
}

@Test func encodesAsBareInteger() throws {
    let data = try JSONEncoder().encode(MediaTime(microseconds: 42))
    #expect(String(decoding: data, as: UTF8.self) == "42")
    #expect(try JSONDecoder().decode(MediaTime.self, from: data) == MediaTime(microseconds: 42))
}
