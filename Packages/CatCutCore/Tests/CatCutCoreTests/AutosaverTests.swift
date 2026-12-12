import Foundation
import Testing
@testable import CatCutCore

actor SaveRecorder {
    var saved: [Project] = []
    func add(_ p: Project) { saved.append(p) }
}

struct SaveFailed: Error {}

@Test func coalescesRapidChanges() async throws {
    let recorder = SaveRecorder()
    let saver = Autosaver(delay: .milliseconds(50)) { await recorder.add($0) }
    var p = Project(name: "0")
    for i in 1...5 {
        p.name = "\(i)"
        await saver.schedule(p)
    }
    try await Task.sleep(for: .milliseconds(300))
    let saved = await recorder.saved
    #expect(saved.count == 1)
    #expect(saved.first?.name == "5")
}

@Test func flushSavesImmediately() async throws {
    let recorder = SaveRecorder()
    let saver = Autosaver(delay: .seconds(60)) { await recorder.add($0) }
    await saver.schedule(Project(name: "ya"))
    try await saver.flush()
    #expect(await recorder.saved.map(\.name) == ["ya"])
    // Nothing pending: a second flush saves nothing more.
    try await saver.flush()
    #expect(await recorder.saved.count == 1)
}

@Test func saveErrorIsKept() async throws {
    let saver = Autosaver(delay: .milliseconds(10)) { _ in throw SaveFailed() }
    await saver.schedule(Project(name: "x"))
    try await Task.sleep(for: .milliseconds(200))
    #expect(await saver.lastError is SaveFailed)
    // Still usable after a failure.
    await saver.schedule(Project(name: "y"))
    await #expect(throws: SaveFailed.self) { try await saver.flush() }
}

actor FlakySaver {
    var failuresLeft = 1
    var saved: [Project] = []
    func save(_ p: Project) throws {
        if failuresLeft > 0 { failuresLeft -= 1; throw SaveFailed() }
        saved.append(p)
    }
}

@Test func failedSaveIsRetriedOnNextFlush() async throws {
    let flaky = FlakySaver()
    let saver = Autosaver(delay: .seconds(60)) { try await flaky.save($0) }
    await saver.schedule(Project(name: "importante"))
    await #expect(throws: SaveFailed.self) { try await saver.flush() }
    try await saver.flush()
    #expect(await flaky.saved.map(\.name) == ["importante"])
}
