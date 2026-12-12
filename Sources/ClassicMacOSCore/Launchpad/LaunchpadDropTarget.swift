import Foundation

/// Uses the same window coordinate space as the drag, independent of grid size or screen resolution.
enum LaunchpadDropTarget {
    static func entryID(at point: CGPoint, sourceAppID: String, frames: [String: CGRect]) -> String? {
        let sourceID = "app:\(sourceAppID)"
        return frames.first { id, frame in
            id != sourceID && frame.contains(point)
        }?.key
    }
}
