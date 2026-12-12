import Foundation
import Testing
@testable import CatCutCore

func temporaryRoot() -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("catcut-tests-\(UUID().uuidString)")
    try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

@Test func createThenLoadRoundTrips() throws {
    let store = ProjectStore(root: temporaryRoot())
    let p = try store.create(name: "Video 1", canvas: Canvas(aspect: .r16x9, fps: 60))
    #expect(try store.load(p.id) == p)
    #expect(FileManager.default.fileExists(atPath: store.folder(for: p.id).appendingPathComponent("project.json").path))
}

@Test func saveThenLoadKeepsEdits() throws {
    let store = ProjectStore(root: temporaryRoot())
    var p = try store.create(name: "x", canvas: Canvas())
    let a = videoAsset(4)
    p.assets.append(a)
    p.insertClips([p.makeClip(for: a)], at: 0)
    try store.save(p)
    #expect(try store.load(p.id) == p)
}

@Test func loadMissingThrowsNotFound() {
    let store = ProjectStore(root: temporaryRoot())
    #expect(throws: ProjectStoreError.notFound) { try store.load(UUID()) }
}

@Test func listSortedByModifiedDesc() throws {
    let store = ProjectStore(root: temporaryRoot())
    var old = try store.create(name: "viejo", canvas: Canvas())
    old.modifiedAt = Date(timeIntervalSince1970: 100)
    try store.save(old)
    var new = try store.create(name: "nuevo", canvas: Canvas())
    new.modifiedAt = Date(timeIntervalSince1970: 200)
    try store.save(new)
    #expect(store.list().map(\.name) == ["nuevo", "viejo"])
}

@Test func corruptJSONFallsBackToBackup() throws {
    let store = ProjectStore(root: temporaryRoot())
    var p = try store.create(name: "primero", canvas: Canvas())
    try store.save(p)
    let firstSaved = p
    p.name = "segundo"
    try store.save(p)
    try Data("{basura".utf8).write(to: store.folder(for: p.id).appendingPathComponent("project.json"))
    #expect(try store.load(p.id) == firstSaved)
}

@Test func truncatedJSONFallsBackToBackup() throws {
    let store = ProjectStore(root: temporaryRoot())
    var p = try store.create(name: "uno", canvas: Canvas())
    let first = p
    p.name = "dos"
    try store.save(p)
    let file = store.folder(for: p.id).appendingPathComponent("project.json")
    let bytes = try Data(contentsOf: file)
    try bytes.prefix(bytes.count / 2).write(to: file)
    #expect(try store.load(p.id) == first)
}

@Test func corruptWithoutBackupThrowsUnreadable() throws {
    let store = ProjectStore(root: temporaryRoot())
    let p = try store.create(name: "x", canvas: Canvas())
    try Data("nada".utf8).write(to: store.folder(for: p.id).appendingPathComponent("project.json"))
    #expect(throws: ProjectStoreError.unreadable) { try store.load(p.id) }
}

@Test func newerSchemaThrowsAndDoesNotOverwrite() throws {
    let store = ProjectStore(root: temporaryRoot())
    let p = try store.create(name: "x", canvas: Canvas())
    let file = store.folder(for: p.id).appendingPathComponent("project.json")
    let future = Data(#"{"schemaVersion": 99, "something": "new"}"#.utf8)
    try future.write(to: file)
    #expect(throws: ProjectStoreError.newerSchema(found: 99)) { try store.load(p.id) }
    #expect(try Data(contentsOf: file) == future)
    #expect(store.list().isEmpty)
}

@Test func listSkipsUnreadableFolders() throws {
    let root = temporaryRoot()
    let store = ProjectStore(root: root)
    _ = try store.create(name: "bueno", canvas: Canvas())
    let broken = root.appendingPathComponent("\(UUID().uuidString).catcut")
    try FileManager.default.createDirectory(at: broken, withIntermediateDirectories: true)
    try Data("x".utf8).write(to: broken.appendingPathComponent("project.json"))
    try FileManager.default.createDirectory(at: root.appendingPathComponent("otra-carpeta"), withIntermediateDirectories: true)
    #expect(store.list().map(\.name) == ["bueno"])
}

@Test func duplicateGetsNewIDAndCopyName() throws {
    let store = ProjectStore(root: temporaryRoot())
    var p = try store.create(name: "Receta", canvas: Canvas(aspect: .r1x1))
    p.assets.append(videoAsset(2))
    try store.save(p)
    let copy = try store.duplicate(p.id)
    #expect(copy.id != p.id)
    #expect(copy.name == "Receta (copia)")
    #expect(copy.assets == p.assets)
    #expect(copy.canvas == p.canvas)
    #expect(try store.load(copy.id) == copy)
}

@Test func renamePersists() throws {
    let store = ProjectStore(root: temporaryRoot())
    let p = try store.create(name: "a", canvas: Canvas())
    try store.rename(p.id, to: "b")
    #expect(try store.load(p.id).name == "b")
}

@Test func deleteRemovesFromList() throws {
    let store = ProjectStore(root: temporaryRoot())
    let p = try store.create(name: "a", canvas: Canvas())
    try store.delete(p.id)
    #expect(store.list().isEmpty)
}

@Test func summaryHasDurationAndThumbnail() throws {
    let store = ProjectStore(root: temporaryRoot())
    var p = try store.create(name: "a", canvas: Canvas())
    p.assets.append(videoAsset(5))
    p.insertClips([p.makeClip(for: p.assets[0])], at: 0)
    try store.save(p)
    try store.saveThumbnail(Data([0xFF, 0xD8]), for: p.id)
    let summary = try #require(store.list().first)
    #expect(summary.duration == sec(5))
    #expect(summary.thumbnailURL?.lastPathComponent == "thumbnail.jpg")
}
