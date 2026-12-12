import Foundation

/// Undo/redo by whole-project snapshots, unlimited for the session.
/// Callers record once per user action (a drag records once, on release).
public struct EditHistory: Sendable {
    private struct Entry: Sendable {
        var project: Project
        var label: String
    }

    private var undoStack: [Entry] = []
    private var redoStack: [Entry] = []

    public init() {}

    public var canUndo: Bool { !undoStack.isEmpty }
    public var canRedo: Bool { !redoStack.isEmpty }
    public var undoLabel: String? { undoStack.last?.label }

    /// Saves the state before an action and clears the redo stack.
    public mutating func record(before: Project, label: String) {
        undoStack.append(Entry(project: before, label: label))
        redoStack.removeAll()
    }

    public mutating func undo(current: Project) -> Project? {
        guard let entry = undoStack.popLast() else { return nil }
        redoStack.append(Entry(project: current, label: entry.label))
        return entry.project
    }

    public mutating func redo(current: Project) -> Project? {
        guard let entry = redoStack.popLast() else { return nil }
        undoStack.append(Entry(project: current, label: entry.label))
        return entry.project
    }
}
