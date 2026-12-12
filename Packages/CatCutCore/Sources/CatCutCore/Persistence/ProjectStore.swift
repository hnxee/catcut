import Foundation

public struct ProjectSummary: Identifiable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var modifiedAt: Date
    public var duration: MediaTime
    public var thumbnailURL: URL?
}

public enum ProjectStoreError: Error, Equatable {
    case notFound
    case unreadable
    case newerSchema(found: Int)
}

/// Projects live in `<root>/<id>.catcut/project.json`, with the previous save kept as `project.json.bak`.
public struct ProjectStore: Sendable {
    public let root: URL

    private static let projectFile = "project.json"
    private static let backupFile = "project.json.bak"
    private static let thumbnailFile = "thumbnail.jpg"
    private static let folderExtension = "catcut"

    public init(root: URL) {
        self.root = root
    }

    /// `~/Movies/CatCut`
    public static var defaultRoot: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Movies", isDirectory: true)
            .appendingPathComponent("CatCut", isDirectory: true)
    }

    public func folder(for id: UUID) -> URL {
        root.appendingPathComponent("\(id.uuidString).\(Self.folderExtension)", isDirectory: true)
    }

    public func create(name: String, canvas: Canvas) throws -> Project {
        let project = Project(name: name, canvas: canvas)
        try save(project)
        return project
    }

    /// Keeps the current file as the backup, then writes atomically.
    public func save(_ project: Project) throws {
        let fm = FileManager.default
        let dir = folder(for: project.id)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        let file = dir.appendingPathComponent(Self.projectFile)
        let backup = dir.appendingPathComponent(Self.backupFile)
        if fm.fileExists(atPath: file.path), (try? decode(file)) != nil {
            // Only a readable save becomes the backup, so a bad file never replaces a good backup.
            if fm.fileExists(atPath: backup.path) { try fm.removeItem(at: backup) }
            try fm.copyItem(at: file, to: backup)
        }
        try Project.jsonEncoder().encode(project).write(to: file, options: .atomic)
    }

    /// Loads a project, falling back to the backup when the main file cannot be read.
    /// A file written by a newer CatCut is never read or touched.
    public func load(_ id: UUID) throws -> Project {
        let dir = folder(for: id)
        let file = dir.appendingPathComponent(Self.projectFile)
        guard FileManager.default.fileExists(atPath: file.path) else { throw ProjectStoreError.notFound }
        do {
            return try decode(file)
        } catch let error as ProjectStoreError where error != .unreadable {
            throw error
        } catch {
            let backup = dir.appendingPathComponent(Self.backupFile)
            guard let project = try? decode(backup) else { throw ProjectStoreError.unreadable }
            return project
        }
    }

    public func list() -> [ProjectSummary] {
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil) else { return [] }
        return entries
            .filter { $0.pathExtension == Self.folderExtension }
            .compactMap { url -> ProjectSummary? in
                guard let id = UUID(uuidString: url.deletingPathExtension().lastPathComponent),
                      let p = try? load(id) else { return nil }
                let thumb = url.appendingPathComponent(Self.thumbnailFile)
                return ProjectSummary(id: p.id, name: p.name, modifiedAt: p.modifiedAt, duration: p.duration,
                                      thumbnailURL: fm.fileExists(atPath: thumb.path) ? thumb : nil)
            }
            .sorted { $0.modifiedAt > $1.modifiedAt }
    }

    public func rename(_ id: UUID, to name: String) throws {
        var p = try load(id)
        p.name = name
        p.touch()
        try save(p)
    }

    public func duplicate(_ id: UUID) throws -> Project {
        let original = try load(id)
        var copy = Project(name: "\(original.name) (copia)", canvas: original.canvas)
        copy.assets = original.assets
        copy.mainTrack = original.mainTrack
        copy.isMagnetEnabled = original.isMagnetEnabled
        try save(copy)
        let thumb = folder(for: id).appendingPathComponent(Self.thumbnailFile)
        if FileManager.default.fileExists(atPath: thumb.path) {
            try? FileManager.default.copyItem(at: thumb, to: folder(for: copy.id).appendingPathComponent(Self.thumbnailFile))
        }
        return copy
    }

    /// Moves the project to the Trash on macOS, so a mistaken delete can be recovered.
    public func delete(_ id: UUID) throws {
        let dir = folder(for: id)
        guard FileManager.default.fileExists(atPath: dir.path) else { throw ProjectStoreError.notFound }
        #if os(macOS)
        try FileManager.default.trashItem(at: dir, resultingItemURL: nil)
        #else
        try FileManager.default.removeItem(at: dir)
        #endif
    }

    public func saveThumbnail(_ jpeg: Data, for id: UUID) throws {
        try jpeg.write(to: folder(for: id).appendingPathComponent(Self.thumbnailFile), options: .atomic)
    }

    private struct SchemaProbe: Decodable {
        var schemaVersion: Int
    }

    private func decode(_ file: URL) throws -> Project {
        guard let data = try? Data(contentsOf: file),
              let probe = try? JSONDecoder().decode(SchemaProbe.self, from: data) else {
            throw ProjectStoreError.unreadable
        }
        if probe.schemaVersion > Project.currentSchemaVersion {
            throw ProjectStoreError.newerSchema(found: probe.schemaVersion)
        }
        guard let project = try? Project.jsonDecoder().decode(Project.self, from: data) else {
            throw ProjectStoreError.unreadable
        }
        return project
    }
}
