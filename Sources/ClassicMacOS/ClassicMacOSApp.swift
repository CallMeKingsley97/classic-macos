import AppKit
import ClassicMacOSCore
import SwiftUI

@main
struct ClassicMacOSApp: App {
    @NSApplicationDelegateAdaptor(ClassicMacOSAppDelegate.self) private var appDelegate

    private var controller: ClassicMacOSController { appDelegate.controller }

    var body: some Scene {
        MenuBarExtra("Classic macOS", systemImage: "square.grid.3x3.fill") {
            Button("打开经典启动台 (⌥Space)") {
                controller.toggleLaunchpad()
            }

            Divider()

            Toggle(
                "15.5.7 经典交通灯按钮",
                isOn: Binding(
                    get: { controller.settings.isTrafficLightsEnabled },
                    set: { newValue in
                        controller.settings.isTrafficLightsEnabled = newValue
                        controller.syncTrafficLightsState()
                    }
                )
            )

            Button("刷新已安装应用") {
                controller.reloadApplications()
            }

            SettingsLink {
                Text("偏好设置…")
            }

            Divider()

            Button("退出 Classic macOS") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }

        Settings {
            SettingsView(
                settings: controller.settings,
                isAccessibilityTrusted: controller.isAccessibilityTrusted,
                onRequestAccessibility: {
                    controller.requestAccessibilityPermission()
                },
                onToggleTrafficLights: {
                    controller.syncTrafficLightsState()
                },
                onOpenLaunchpad: {
                    controller.toggleLaunchpad()
                },
                onRefreshApps: {
                    controller.reloadApplications()
                }
            )
        }
    }
}
