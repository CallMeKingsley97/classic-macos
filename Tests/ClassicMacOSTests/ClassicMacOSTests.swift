import AppKit
import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import ClassicMacOSCore

@Suite("ClassicMacOS Core Tests")
struct ClassicMacOSTests {
    @Test("AX coordinate conversion to AppKit screen coordinates")
    func testAXToAppKitConversion() {
        let axRect = CGRect(x: 100, y: 40, width: 12, height: 12)
        let converted = TrafficLightGeometry.axRectToAppKitRect(axRect, primaryScreenHeight: 1000)
        #expect(converted == CGRect(x: 100, y: 948, width: 12, height: 12))
    }

    @Test("Overlay frame unions all traffic light buttons with padding")
    func testOverlayFrameUnion() {
        let buttons = [
            TrafficLightButtonFrame(kind: .close, axFrame: CGRect(x: 20, y: 30, width: 12, height: 12)),
            TrafficLightButtonFrame(kind: .minimize, axFrame: CGRect(x: 40, y: 30, width: 12, height: 12)),
            TrafficLightButtonFrame(kind: .zoom, axFrame: CGRect(x: 60, y: 30, width: 12, height: 12))
        ]
        let frame = TrafficLightGeometry.overlayFrame(for: buttons, primaryScreenHeight: 900, padding: 2)
        #expect(frame == CGRect(x: 18, y: 856, width: 56, height: 16))
    }

    @Test("Launchpad pagination and search filtering")
    @MainActor
    func testLaunchpadPaginationAndSearch() {
        let sampleApps = (1...40).map { index in
            AppItem(
                name: index == 1 ? "Safari" : "App \(index)",
                bundleIdentifier: "com.example.app\(index)",
                url: URL(fileURLWithPath: "/Applications/App\(index).app")
            )
        }

        let vm = LaunchpadViewModel(
            columns: 7,
            rows: 5,
            initialApps: sampleApps,
            layoutStore: LaunchpadLayoutStore(fileURL: FileManager.default.temporaryDirectory.appendingPathComponent("test_layout_\(UUID().uuidString).json"))
        )
        #expect(vm.pageSize == 35)
        #expect(vm.pageCount == 2)
        #expect(vm.currentPageApps.count == 35)

        vm.nextPage()
        #expect(vm.currentPage == 1)
        #expect(vm.currentPageApps.count == 5)

        vm.searchText = "safari"
        #expect(vm.currentPage == 0)
        #expect(vm.filteredApps.count == 1)
        #expect(vm.filteredApps.first?.name == "Safari")
    }

    @Test("Launchpad folder creation, rename, dissolve, and system app uninstall guard")
    @MainActor
    func testFolderAndUninstallLogic() {
        let tempLayout = FileManager.default.temporaryDirectory.appendingPathComponent("folder_test_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempLayout) }

        let app1 = AppItem(name: "AppA", bundleIdentifier: "com.test.a", url: URL(fileURLWithPath: "/Applications/AppA.app"))
        let app2 = AppItem(name: "AppB", bundleIdentifier: "com.test.b", url: URL(fileURLWithPath: "/Applications/AppB.app"))
        let sysApp = AppItem(name: "Safari", bundleIdentifier: "com.apple.Safari", url: URL(fileURLWithPath: "/System/Applications/Safari.app"))

        let vm = LaunchpadViewModel(
            columns: 7,
            rows: 5,
            initialApps: [app1, app2, sysApp],
            layoutStore: LaunchpadLayoutStore(fileURL: tempLayout)
        )

        #expect(vm.canUninstall(sysApp) == false)

        let folder = vm.mergeApp(sourceAppID: app2.id, ontoTargetEntryID: "app:\(app1.id)", defaultFolderName: "工具")
        #expect(folder != nil)
        #expect(folder?.appIDs == [app1.id, app2.id])
        #expect(vm.entries.count == 2)

        vm.renameFolder(folderID: folder!.id, newName: "常用工具")
        if case .folder(let renamed) = vm.entries.first {
            #expect(renamed.name == "常用工具")
        } else {
            Issue.record("Expected first entry to be a folder")
        }

        vm.removeAppFromFolder(appID: app2.id, folderID: folder!.id)
        #expect(vm.entries.count == 3)
        #expect(vm.entries.allSatisfy {
            if case .app = $0 { return true }
            return false
        })
    }

    @Test("AppSettings persistence with isolated UserDefaults")
    @MainActor
    func testAppSettingsPersistence() {
        let suiteName = "com.kingsley.classic-macos.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let settings = AppSettings(defaults: defaults)
        #expect(settings.isTrafficLightsEnabled == true)
        #expect(settings.launchpadColumns == 7)
        #expect(settings.launchpadRows == 5)

        settings.isTrafficLightsEnabled = false
        settings.launchpadColumns = 6
        settings.showButtonGlyphsAlways = true

        let reloaded = AppSettings(defaults: defaults)
        #expect(reloaded.isTrafficLightsEnabled == false)
        #expect(reloaded.launchpadColumns == 6)
        #expect(reloaded.showButtonGlyphsAlways == true)
    }

    @Test("Performance benchmark: app scan, icon cache & UI snapshot render")
    @MainActor
    func testPerformanceAndUISnapshot() throws {
        let scanStart = ContinuousClock.now
        let apps = ApplicationScanner.scanInstalledApps()
        let scanElapsed = scanStart.duration(to: .now)
        #expect(!apps.isEmpty)

        AppIconCache.shared.clear()
        let firstLoadStart = ContinuousClock.now
        AppIconCache.shared.preload(Array(apps.prefix(35)))
        let firstLoadElapsed = firstLoadStart.duration(to: .now)

        let cachedStart = ContinuousClock.now
        for app in apps.prefix(35) {
            _ = AppIconCache.shared.icon(for: app)
        }
        let cachedElapsed = cachedStart.duration(to: .now)

        print("BENCHMARK_APPS_COUNT=\(apps.count)")
        print("BENCHMARK_SCAN_MS=\(scanElapsed.components.seconds * 1000 + Int64(scanElapsed.components.attoseconds / 1_000_000_000_000_000))")
        print("BENCHMARK_ICON_COLD_35_MS=\(firstLoadElapsed.components.seconds * 1000 + Int64(firstLoadElapsed.components.attoseconds / 1_000_000_000_000_000))")
        print("BENCHMARK_ICON_HOT_35_US=\(cachedElapsed.components.attoseconds / 1_000_000_000_000)")

        let preview = VStack(spacing: 16) {
            ClassicTrafficLightsView(diameter: 28, spacing: 18, isActive: true, alwaysShowGlyphs: false) { _ in }
            ClassicTrafficLightsView(diameter: 28, spacing: 18, isActive: true, alwaysShowGlyphs: true) { _ in }
            ClassicTrafficLightsView(diameter: 28, spacing: 18, isActive: false, alwaysShowGlyphs: false) { _ in }
        }
        .padding(24)
        .background(Color(red: 0.11, green: 0.11, blue: 0.13))

        let renderer = ImageRenderer(content: preview)
        renderer.scale = 2.0
        if let cgImage = renderer.cgImage {
            let rep = NSBitmapImageRep(cgImage: cgImage)
            if let png = rep.representation(using: .png, properties: [:]) {
                let outURL = URL(fileURLWithPath: "/Users/kingsley/.gemini/antigravity/brain/c2023368-71fb-4601-86f9-345913d2e1dc/scratch/traffic_lights_preview.png")
                try FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
                try png.write(to: outURL)
            }
        }
    }
}
