import Foundation

extension Project {
    /// A clip covering the whole asset, or the default length for a still image.
    public func makeClip(for asset: MediaAsset) -> Clip {
        let length = asset.kind == .image ? Clip.defaultImageDuration : (asset.duration ?? Clip.defaultImageDuration)
        return Clip(assetID: asset.id, sourceRange: TimeRange(start: .zero, duration: length))
    }

    /// Inserts `clips`, in order, before the clip at `index` (clamped to the track).
    public mutating func insertClips(_ clips: [Clip], at index: Int) {
        guard !clips.isEmpty else { return }
        let i = min(max(index, 0), mainTrack.count)
        if !isMagnetEnabled {
            // Place the new clips where the clip at `index` starts, or after the last clip.
            var start = i < mainTrack.count ? mainTrack[i].timelineStart : duration
            var placed = clips
            for k in placed.indices {
                placed[k].timelineStart = start
                start = start + placed[k].timelineDuration
            }
            mainTrack.insert(contentsOf: placed, at: i)
            resolveOverlapsInOrder()
        } else {
            mainTrack.insert(contentsOf: clips, at: i)
            normalizeMainTrack()
        }
        touch()
    }

    public mutating func moveClip(_ id: UUID, toIndex: Int) {
        guard let from = mainTrack.firstIndex(where: { $0.id == id }) else { return }
        var clip = mainTrack.remove(at: from)
        let to = min(max(toIndex, 0), mainTrack.count)
        if !isMagnetEnabled {
            clip.timelineStart = to < mainTrack.count ? mainTrack[to].timelineStart : duration
            mainTrack.insert(clip, at: to)
            resolveOverlapsInOrder()
        } else {
            mainTrack.insert(clip, at: to)
            normalizeMainTrack()
        }
        touch()
    }

    public mutating func deleteClips(_ ids: Set<UUID>) {
        let before = mainTrack.count
        mainTrack.removeAll { ids.contains($0.id) }
        guard mainTrack.count != before else { return }
        normalizeMainTrack()
        touch()
    }

    /// Magnet on: packs clips from zero with no gaps, keeping their order.
    /// Magnet off: orders clips by start time and pushes overlapping clips to the right.
    public mutating func normalizeMainTrack() {
        if isMagnetEnabled {
            var t = MediaTime.zero
            for i in mainTrack.indices {
                mainTrack[i].timelineStart = t
                t = t + mainTrack[i].timelineDuration
            }
        } else {
            // Stable sort: ties keep their current order.
            mainTrack = mainTrack.enumerated()
                .sorted { ($0.element.timelineStart, $0.offset) < ($1.element.timelineStart, $1.offset) }
                .map(\.element)
            resolveOverlapsInOrder()
        }
    }

    public mutating func setMagnet(_ enabled: Bool) {
        guard enabled != isMagnetEnabled else { return }
        isMagnetEnabled = enabled
        normalizeMainTrack()
        touch()
    }

    /// The index of the clip playing at `time`. At a boundary, the later clip.
    public func clipIndex(at time: MediaTime) -> Int? {
        mainTrack.firstIndex { $0.timelineRange.contains(time) }
    }

    public mutating func touch(now: Date = .now) {
        modifiedAt = max(modifiedAt, now)
    }

    /// Keeps array order and moves each clip right until it no longer overlaps the previous one.
    private mutating func resolveOverlapsInOrder() {
        guard mainTrack.count > 1 else { return }
        for i in 1..<mainTrack.count {
            let previousEnd = mainTrack[i - 1].timelineRange.end
            if mainTrack[i].timelineStart < previousEnd {
                mainTrack[i].timelineStart = previousEnd
            }
        }
    }
}
