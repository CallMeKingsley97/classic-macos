import AppKit
import Foundation

public struct AppItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let bundleIdentifier: String?
    public let url: URL

    public init(name: String, bundleIdentifier: String?, url: URL) {
        self.id = url.path
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.url = url
    }
}

public enum ApplicationScanner {
    private static let defaultSearchDirectories: [URL] = [
        URL(fileURLWithPath: "/Applications", isDirectory: true),
        URL(fileURLWithPath: "/System/Applications", isDirectory: true),
        URL(fileURLWithPath: "/System/Applications/Utilities", isDirectory: true),
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications", isDirectory: true)
    ]

    public static func scanInstalledApps(directories: [URL]? = nil) -> [AppItem] {
        let roots = directories ?? defaultSearchDirectories
        let fm = FileManager.default
        var seenPaths = Set<String>()
        var results: [AppItem] = []

        for root in roots {
            guard fm.fileExists(atPath: root.path) else { continue }
            guard let contents = try? fm.contentsOfDirectory(
                at: root,
                includingPropertiesForKeys: [.isDirectoryKey, .localizedNameKey],
                options: [.skipsHiddenFiles]
            ) else {
                continue
            }

            for url in contents where url.pathExtension.lowercased() == "app" {
                let standardizedPath = url.standardizedFileURL.path
                guard seenPaths.insert(standardizedPath).inserted else { continue }

                let bundle = Bundle(url: url)
                let displayName =
                    (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                    ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
                    ?? url.deletingPathExtension().lastPathComponent

                let item = AppItem(
                    name: displayName,
                    bundleIdentifier: bundle?.bundleIdentifier,
                    url: url
                )
                results.append(item)
            }
        }

        return results.sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }
}
