import Foundation

public enum TrimEdge: Sendable {
    case leading, trailing
}

extension Project {
    private var oneFrame: MediaTime { MediaTime.frameDuration(fps: canvas.fps) }

    /// The shortest source length that still plays for one frame at `speed`.
    private func minimumSourceLength(speed: Double) -> MediaTime {
        MediaTime(microseconds: Int64((Double(oneFrame.microseconds) * speed).rounded(.up)))
    }

    /// Splits the clip playing at `time`. Both halves must keep at least one frame.
    /// Returns the id of the new right-hand clip, or `nil` if nothing was split.
    @discardableResult
    public mutating func split(at time: MediaTime) -> UUID? {
        guard let i = mainTrack.firstIndex(where: { $0.timelineRange.strictlyContains(time) }) else { return nil }
        let clip = mainTrack[i]
        let offset = time - clip.timelineStart
        guard offset >= oneFrame, clip.timelineRange.end - time >= oneFrame else { return nil }

        let sourceOffset = offset * clip.speed
        var left = clip
        left.sourceRange.duration = sourceOffset
        var right = Clip(assetID: clip.assetID,
                         sourceRange: TimeRange(start: clip.sourceRange.start + sourceOffset,
                                                duration: clip.sourceRange.duration - sourceOffset),
                         timelineStart: time)
        right.speed = clip.speed
        right.volume = clip.volume
        right.isMuted = clip.isMuted

        mainTrack[i] = left
        mainTrack.insert(right, at: i + 1)
        normalizeMainTrack()
        touch()
        return right.id
    }

    /// Moves one edge of a clip to timeline time `t`, kept within the source media
    /// (still images have no limit when lengthened) and to at least one frame.
    public mutating func trim(_ id: UUID, edge: TrimEdge, toTimelineTime t: MediaTime) {
        guard let i = mainTrack.firstIndex(where: { $0.id == id }) else { return }
        var clip = mainTrack[i]
        let minSource = minimumSourceLength(speed: clip.speed)
        let asset = asset(clip.assetID)
        let isStill = asset?.kind == .image
        let sourceLength = isStill ? nil : asset?.duration

        switch edge {
        case .trailing:
            var newDuration = (t - clip.timelineStart) * clip.speed
            if let sourceLength {
                newDuration = min(newDuration, sourceLength - clip.sourceRange.start)
            }
            clip.sourceRange.duration = max(newDuration, minSource)

        case .leading:
            let sourceEnd = clip.sourceRange.end
            let delta = (t - clip.timelineStart) * clip.speed
            if isStill {
                // A still has no source position: only its length changes.
                let newDuration = max(clip.sourceRange.duration - delta, minSource)
                clip.timelineStart = clip.timelineStart + (clip.sourceRange.duration - newDuration) / clip.speed
                clip.sourceRange.duration = newDuration
            } else {
                var newStart = clip.sourceRange.start + delta
                newStart = max(newStart, .zero)
                newStart = min(newStart, sourceEnd - minSource)
                clip.timelineStart = clip.timelineStart + (newStart - clip.sourceRange.start) / clip.speed
                clip.sourceRange = TimeRange(start: newStart, duration: sourceEnd - newStart)
            }
            if clip.timelineStart < .zero { clip.timelineStart = .zero }
        }

        guard clip != mainTrack[i] else { return }
        mainTrack[i] = clip
        normalizeMainTrack()
        touch()
    }

    /// Removes the part of the clip under the playhead that lies before it (CapCut "Q").
    public mutating func deleteLeftOfPlayhead(_ time: MediaTime) {
        guard let clip = mainTrack.first(where: { $0.timelineRange.strictlyContains(time) }) else { return }
        trim(clip.id, edge: .leading, toTimelineTime: time)
    }

    /// Removes the part of the clip under the playhead that lies after it (CapCut "W").
    public mutating func deleteRightOfPlayhead(_ time: MediaTime) {
        guard let clip = mainTrack.first(where: { $0.timelineRange.strictlyContains(time) }) else { return }
        trim(clip.id, edge: .trailing, toTimelineTime: time)
    }
}
