import Foundation
import os

public struct AppFolder: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public var name: String
    public var appIDs: [String]

    public init(id: String = UUID().uuidString, name: String, appIDs: [String]) {
        self.id = id
        self.name = name
        self.appIDs = appIDs
    }
}

public enum LaunchpadEntry: Identifiable, Hashable, Codable, Sendable {
    case app(String) // AppItem.id (standardized path)
    case folder(AppFolder)

    public var id: String {
        switch self {
        case .app(let appID):
            return "app:\(appID)"
        case .folder(let folder):
            return "folder:\(folder.id)"
        }
    }
}

public final class LaunchpadLayoutStore: Sendable {
    private static let logger = Logger(subsystem: "com.kingsley.classic-macos", category: "LayoutStore")
    private let fileURL: URL

    public init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support", isDirectory: true)
            self.fileURL = appSupport
                .appendingPathComponent("ClassicMacOS", isDirectory: true)
                .appendingPathComponent("launchpad_layout.json")
        }
    }

    public func load() -> [LaunchpadEntry]? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        do {
            let data = try Data(contentsOf: fileURL)
            return try JSONDecoder().decode([LaunchpadEntry].self, from: data)
        } catch {
            Self.logger.error("Failed to load launchpad layout: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    public func save(_ entries: [LaunchpadEntry]) {
        do {
            let dir = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted]
            let data = try encoder.encode(entries)
            try data.write(to: fileURL, options: [.atomic])
        } catch {
            Self.logger.error("Failed to save launchpad layout: \(error.localizedDescription, privacy: .public)")
        }
    }
}
