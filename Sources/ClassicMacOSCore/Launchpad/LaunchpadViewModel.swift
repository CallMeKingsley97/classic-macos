import AppKit
import Foundation
import Observation
import os

@MainActor
@Observable
public final class LaunchpadViewModel {
    private nonisolated static let logger = Logger(subsystem: "com.kingsley.classic-macos", category: "Launchpad")

    public private(set) var allApps: [AppItem] = []
    public var searchText: String = "" {
        didSet {
            currentPage = 0
        }
    }
    public var currentPage: Int = 0
    public let columns: Int
    public let rows: Int

    public var pageSize: Int {
        max(1, columns * rows)
    }

    public var filteredApps: [AppItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return allApps }
        return allApps.filter { app in
            app.name.localizedCaseInsensitiveContains(query)
                || (app.bundleIdentifier?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    public var pageCount: Int {
        let total = filteredApps.count
        guard total > 0 else { return 1 }
        return (total + pageSize - 1) / pageSize
    }

    public var currentPageApps: [AppItem] {
        let apps = filteredApps
        guard !apps.isEmpty else { return [] }
        let safePage = min(max(0, currentPage), pageCount - 1)
        let start = safePage * pageSize
        let end = min(start + pageSize, apps.count)
        guard start < end else { return [] }
        return Array(apps[start..<end])
    }

    public init(columns: Int = 7, rows: Int = 5, initialApps: [AppItem]? = nil) {
        self.columns = max(1, columns)
        self.rows = max(1, rows)
        if let initialApps {
            self.allApps = initialApps
        }
    }

    public func reloadApplications() {
        allApps = ApplicationScanner.scanInstalledApps()
        AppIconCache.shared.preload(allApps)
        currentPage = min(currentPage, max(0, pageCount - 1))
        Self.logger.info("Loaded \(self.allApps.count) applications for Launchpad")
    }

    public func nextPage() {
        guard currentPage < pageCount - 1 else { return }
        currentPage += 1
    }

    public func previousPage() {
        guard currentPage > 0 else { return }
        currentPage -= 1
    }

    public func goToPage(_ index: Int) {
        currentPage = min(max(0, index), max(0, pageCount - 1))
    }

    public func launch(_ app: AppItem, onDismiss: () -> Void) {
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        NSWorkspace.shared.openApplication(at: app.url, configuration: config) { _, error in
            if let error {
                Self.logger.error("Failed to launch \(app.name, privacy: .public): \(error.localizedDescription, privacy: .public)")
            }
        }
        onDismiss()
    }

    public func revealInFinder(_ app: AppItem) {
        NSWorkspace.shared.activateFileViewerSelecting([app.url])
    }
}
