import AppKit
import Foundation

@MainActor
public final class AppIconCache {
    public static let shared = AppIconCache()
    private var cache: [String: NSImage] = [:]

    private init() {}

    public func icon(for app: AppItem) -> NSImage {
        if let cached = cache[app.id] {
            return cached
        }
        let icon = NSWorkspace.shared.icon(forFile: app.url.path)
        icon.size = NSSize(width: 128, height: 128)
        cache[app.id] = icon
        return icon
    }

    public func preload(_ apps: [AppItem]) {
        for app in apps {
            _ = icon(for: app)
        }
    }

    public func clear() {
        cache.removeAll()
    }
}
