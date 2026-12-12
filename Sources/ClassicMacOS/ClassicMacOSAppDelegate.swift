import AppKit
import ClassicMacOSCore

@MainActor
final class ClassicMacOSAppDelegate: NSObject, NSApplicationDelegate {
    let controller = ClassicMacOSController()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // MenuBarExtra can select accessory mode; keep the launcher in the Dock.
        NSApp.setActivationPolicy(.regular)
        controller.launchpadController.show()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // Reopening is idempotent: repeated Dock clicks must never dismiss the launcher.
        controller.launchpadController.show()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
