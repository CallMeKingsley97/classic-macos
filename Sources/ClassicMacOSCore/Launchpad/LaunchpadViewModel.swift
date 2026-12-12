import AppKit
import Foundation
import Observation
import os

@MainActor
@Observable
public final class LaunchpadViewModel {
    private nonisolated static let logger = Logger(subsystem: "com.kingsley.classic-macos", category: "Launchpad")

    public private(set) var allApps: [AppItem] = []
    public private(set) var appsByID: [String: AppItem] = [:]
    public private(set) var entries: [LaunchpadEntry] = []

    public var searchText: String = "" {
        didSet {
            currentPage = 0
            if !searchText.isEmpty {
                openedFolderID = nil
            }
        }
    }
    public var currentPage: Int = 0
    public var isEditing: Bool = false
    public var openedFolderID: String?
    public var pendingUninstallApp: AppItem?

    public let columns: Int
    public let rows: Int
    private let layoutStore: LaunchpadLayoutStore

    public var pageSize: Int {
        max(1, columns * rows)
    }

    public var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public var filteredApps: [AppItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return allApps }
        return allApps.filter { app in
            app.name.localizedCaseInsensitiveContains(query)
                || (app.bundleIdentifier?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    public var displayedEntries: [LaunchpadEntry] {
        if isSearching {
            return filteredApps.map { .app($0.id) }
        }
        return entries
    }

    public var pageCount: Int {
        let total = displayedEntries.count
        guard total > 0 else { return 1 }
        return (total + pageSize - 1) / pageSize
    }

    public var currentPageEntries: [LaunchpadEntry] {
        let list = displayedEntries
        guard !list.isEmpty else { return [] }
        let safePage = min(max(0, currentPage), pageCount - 1)
        let start = safePage * pageSize
        let end = min(start + pageSize, list.count)
        guard start < end else { return [] }
        return Array(list[start..<end])
    }

    public var currentPageApps: [AppItem] {
        currentPageEntries.compactMap { entry in
            if case .app(let id) = entry {
                return appsByID[id]
            }
            return nil
        }
    }

    public var openedFolder: AppFolder? {
        guard let openedFolderID else { return nil }
        for entry in entries {
            if case .folder(let folder) = entry, folder.id == openedFolderID {
                return folder
            }
        }
        return nil
    }

    public init(
        columns: Int = 7,
        rows: Int = 5,
        initialApps: [AppItem]? = nil,
        layoutStore: LaunchpadLayoutStore = LaunchpadLayoutStore()
    ) {
        self.columns = max(1, columns)
        self.rows = max(1, rows)
        self.layoutStore = layoutStore
        if let initialApps {
            applyScannedApps(initialApps, persist: false)
        }
    }

    public func reloadApplications() {
        let scanned = ApplicationScanner.scanInstalledApps()
        AppIconCache.shared.preload(scanned)
        applyScannedApps(scanned, persist: true)
        Self.logger.info("Loaded \(self.allApps.count) applications for Launchpad")
    }

    private func applyScannedApps(_ apps: [AppItem], persist: Bool) {
        allApps = apps
        appsByID = Dictionary(uniqueKeysWithValues: apps.map { ($0.id, $0) })

        let validIDs = Set(apps.map(\.id))
        let baseEntries = entries.isEmpty ? (layoutStore.load() ?? []) : entries
        var merged: [LaunchpadEntry] = []
        var placedIDs = Set<String>()

        for entry in baseEntries {
            switch entry {
            case .app(let appID):
                if validIDs.contains(appID), placedIDs.insert(appID).inserted {
                    merged.append(.app(appID))
                }
            case .folder(var folder):
                folder.appIDs = folder.appIDs.filter { validIDs.contains($0) && placedIDs.insert($0).inserted }
                if folder.appIDs.count >= 2 {
                    merged.append(.folder(folder))
                } else if let single = folder.appIDs.first {
                    merged.append(.app(single))
                }
            }
        }

        for app in apps where !placedIDs.contains(app.id) {
            merged.append(.app(app.id))
        }

        entries = merged
        currentPage = min(currentPage, max(0, pageCount - 1))
        if persist {
            layoutStore.save(entries)
        }
    }

    // MARK: - Pagination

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

    // MARK: - Drag, Reorder & Folder Management

    public func moveEntry(sourceID: String, beforeTargetID targetID: String) {
        guard !isSearching, sourceID != targetID else { return }
        guard let sourceIndex = entries.firstIndex(where: { $0.id == sourceID }),
              let targetIndex = entries.firstIndex(where: { $0.id == targetID }) else {
            return
        }
        let item = entries.remove(at: sourceIndex)
        let destination = sourceIndex < targetIndex ? targetIndex - 1 : targetIndex
        entries.insert(item, at: destination)
        layoutStore.save(entries)
    }

    /// Merges a dragged app onto another app (creating a new folder) or into an existing folder.
    @discardableResult
    public func mergeApp(sourceAppID: String, ontoTargetEntryID targetID: String, defaultFolderName: String = "新建文件夹") -> AppFolder? {
        guard !isSearching else { return nil }
        let sourceEntryID = "app:\(sourceAppID)"
        guard sourceEntryID != targetID else { return nil }
        guard let sourceIndex = entries.firstIndex(where: { $0.id == sourceEntryID }),
              let targetIndex = entries.firstIndex(where: { $0.id == targetID }) else {
            return nil
        }

        switch entries[targetIndex] {
        case .app(let targetAppID):
            let folder = AppFolder(name: defaultFolderName, appIDs: [targetAppID, sourceAppID])
            entries[targetIndex] = .folder(folder)
            entries.remove(at: sourceIndex)
            currentPage = min(currentPage, max(0, pageCount - 1))
            layoutStore.save(entries)
            return folder

        case .folder(var folder):
            if !folder.appIDs.contains(sourceAppID) {
                folder.appIDs.append(sourceAppID)
            }
            entries[targetIndex] = .folder(folder)
            entries.remove(at: sourceIndex)
            currentPage = min(currentPage, max(0, pageCount - 1))
            layoutStore.save(entries)
            return folder
        }
    }

    public func renameFolder(folderID: String, newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard let idx = entries.firstIndex(where: {
            if case .folder(let f) = $0 { return f.id == folderID }
            return false
        }) else {
            return
        }
        if case .folder(var folder) = entries[idx] {
            folder.name = trimmed
            entries[idx] = .folder(folder)
            layoutStore.save(entries)
        }
    }

    @discardableResult
    public func removeAppFromFolder(appID: String, folderID: String) -> Bool {
        guard let idx = entries.firstIndex(where: {
            if case .folder(let f) = $0 { return f.id == folderID }
            return false
        }) else {
            return false
        }
        guard case .folder(var folder) = entries[idx], folder.appIDs.contains(appID) else { return false }
        folder.appIDs.removeAll { $0 == appID }

        if folder.appIDs.count >= 2 {
            entries[idx] = .folder(folder)
            entries.insert(.app(appID), at: min(idx + 1, entries.count))
        } else if let remaining = folder.appIDs.first {
            entries[idx] = .app(remaining)
            entries.insert(.app(appID), at: min(idx + 1, entries.count))
            if openedFolderID == folderID {
                openedFolderID = nil
            }
        } else {
            entries[idx] = .app(appID)
            if openedFolderID == folderID {
                openedFolderID = nil
            }
        }
        layoutStore.save(entries)
        return true
    }

    // MARK: - Launch & Uninstall

    public func canUninstall(_ app: AppItem) -> Bool {
        let path = app.url.standardizedFileURL.path
        if path.hasPrefix("/System/") {
            return false
        }
        return FileManager.default.isDeletableFile(atPath: path)
    }

    public func requestUninstall(_ app: AppItem) {
        guard canUninstall(app) else { return }
        pendingUninstallApp = app
    }

    public func confirmUninstall() {
        guard let app = pendingUninstallApp else { return }
        pendingUninstallApp = nil

        NSWorkspace.shared.recycle([app.url]) { [weak self] _, error in
            Task { @MainActor in
                if let error {
                    Self.logger.error("Failed to move \(app.name, privacy: .public) to Trash: \(error.localizedDescription, privacy: .public)")
                    return
                }
                self?.removeAppReferences(appID: app.id)
                Self.logger.info("Moved \(app.name, privacy: .public) to Trash")
            }
        }
    }

    public func removeAppReferences(appID: String) {
        allApps.removeAll { $0.id == appID }
        appsByID.removeValue(forKey: appID)

        var updated: [LaunchpadEntry] = []
        for entry in entries {
            switch entry {
            case .app(let id):
                if id != appID {
                    updated.append(.app(id))
                }
            case .folder(var folder):
                folder.appIDs.removeAll { $0 == appID }
                if folder.appIDs.count >= 2 {
                    updated.append(.folder(folder))
                } else if let remaining = folder.appIDs.first {
                    updated.append(.app(remaining))
                    if openedFolderID == folder.id {
                        openedFolderID = nil
                    }
                } else if openedFolderID == folder.id {
                    openedFolderID = nil
                }
            }
        }
        entries = updated
        currentPage = min(currentPage, max(0, pageCount - 1))
        layoutStore.save(entries)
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

    public func launchFirstSearchResult(onDismiss: () -> Void) {
        guard isSearching, let first = filteredApps.first else { return }
        launch(first, onDismiss: onDismiss)
    }

    public func revealInFinder(_ app: AppItem) {
        NSWorkspace.shared.activateFileViewerSelecting([app.url])
    }
}
