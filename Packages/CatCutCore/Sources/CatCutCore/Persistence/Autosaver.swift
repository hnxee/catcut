import Foundation

/// Saves the latest project state `delay` after the last change.
public actor Autosaver {
    private let delay: Duration
    private let save: @Sendable (Project) async throws -> Void
    private var pending: Project?
    private var timer: Task<Void, Never>?
    public private(set) var lastError: Error?

    public init(delay: Duration = .seconds(1), save: @escaping @Sendable (Project) async throws -> Void) {
        self.delay = delay
        self.save = save
    }

    /// Restarts the delay and keeps only the newest state.
    public func schedule(_ project: Project) {
        pending = project
        timer?.cancel()
        let delay = delay
        timer = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            try? await self?.flush()
        }
    }

    /// Saves now if a change is waiting.
    public func flush() async throws {
        timer?.cancel()
        timer = nil
        guard let project = pending else { return }
        pending = nil
        do {
            try await save(project)
            lastError = nil
        } catch {
            // Keep the unsaved state for the next attempt, unless a newer one arrived meanwhile.
            if pending == nil { pending = project }
            lastError = error
            throw error
        }
    }
}
