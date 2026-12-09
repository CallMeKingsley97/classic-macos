import Foundation
import Observation

@MainActor
@Observable
public final class ClassicMacOSController {
    public let settings: AppSettings
    public let accessibilityService: AccessibilityService
    public let launchpadController: LaunchpadWindowController
    public let trafficLightsCoordinator: TrafficLightsCoordinator
    private var hotkeyManager: GlobalHotkeyManager?

    public private(set) var isAccessibilityTrusted: Bool = false

    public init() {
        let settings = AppSettings()
        let accessibilityService = AccessibilityService()
        self.settings = settings
        self.accessibilityService = accessibilityService
        self.launchpadController = LaunchpadWindowController(settings: settings)
        self.trafficLightsCoordinator = TrafficLightsCoordinator(
            accessibilityService: accessibilityService,
            settings: settings
        )
        self.isAccessibilityTrusted = accessibilityService.isTrusted(prompt: false)

        let manager = GlobalHotkeyManager { [weak self] in
            self?.toggleLaunchpad()
        }
        manager.registerDefaultHotkey()
        self.hotkeyManager = manager

        if settings.isTrafficLightsEnabled {
            trafficLightsCoordinator.start()
        }
    }

    public func toggleLaunchpad() {
        launchpadController.toggle()
    }

    public func reloadApplications() {
        launchpadController.reloadApplications()
    }

    public func syncTrafficLightsState() {
        isAccessibilityTrusted = accessibilityService.isTrusted(prompt: false)
        if settings.isTrafficLightsEnabled {
            trafficLightsCoordinator.start()
        } else {
            trafficLightsCoordinator.stop()
        }
    }

    public func requestAccessibilityPermission() {
        _ = accessibilityService.isTrusted(prompt: true)
        accessibilityService.openAccessibilitySettings()
        isAccessibilityTrusted = accessibilityService.isTrusted(prompt: false)
    }
}
