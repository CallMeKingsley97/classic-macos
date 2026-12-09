import SwiftUI

public struct SettingsView: View {
    @Bindable var settings: AppSettings
    let isAccessibilityTrusted: Bool
    let onRequestAccessibility: () -> Void
    let onToggleTrafficLights: () -> Void
    let onOpenLaunchpad: () -> Void
    let onRefreshApps: () -> Void

    public init(
        settings: AppSettings,
        isAccessibilityTrusted: Bool,
        onRequestAccessibility: @escaping () -> Void,
        onToggleTrafficLights: @escaping () -> Void,
        onOpenLaunchpad: @escaping () -> Void,
        onRefreshApps: @escaping () -> Void
    ) {
        self.settings = settings
        self.isAccessibilityTrusted = isAccessibilityTrusted
        self.onRequestAccessibility = onRequestAccessibility
        self.onToggleTrafficLights = onToggleTrafficLights
        self.onOpenLaunchpad = onOpenLaunchpad
        self.onRefreshApps = onRefreshApps
    }

    public var body: some View {
        Form {
            Section("15.5.7 经典窗口控制按钮 (交通灯)") {
                HStack {
                    Text("实时预览")
                    Spacer()
                    ClassicTrafficLightsView(
                        diameter: 14,
                        spacing: 9,
                        isActive: true,
                        alwaysShowGlyphs: settings.showButtonGlyphsAlways
                    ) { _ in }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.black.opacity(0.82))
                    )
                }

                Toggle("启用全局 15.5.7 交通灯覆盖", isOn: $settings.isTrafficLightsEnabled)
                    .onChange(of: settings.isTrafficLightsEnabled) { _, _ in
                        onToggleTrafficLights()
                    }

                Toggle("始终显示按钮内部符号 (× − ⤢)", isOn: $settings.showButtonGlyphsAlways)
                    .onChange(of: settings.showButtonGlyphsAlways) { _, _ in
                        onToggleTrafficLights()
                    }

                HStack {
                    Label(
                        isAccessibilityTrusted ? "辅助功能权限已授权" : "需要辅助功能权限以追踪窗口按钮",
                        systemImage: isAccessibilityTrusted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"
                    )
                    .foregroundStyle(isAccessibilityTrusted ? .green : .orange)
                    Spacer()
                    if !isAccessibilityTrusted {
                        Button("前往授权") {
                            onRequestAccessibility()
                        }
                    }
                }
            }

            Section("15.5.7 经典启动台 (Launchpad)") {
                LabeledContent("全局快捷键", value: "Option (⌥) + Space")

                Stepper("每页列数：\(settings.launchpadColumns)", value: $settings.launchpadColumns, in: 5...9)
                Stepper("每页行数：\(settings.launchpadRows)", value: $settings.launchpadRows, in: 4...7)

                HStack {
                    Button("立即打开启动台") {
                        onOpenLaunchpad()
                    }
                    Button("重新扫描应用") {
                        onRefreshApps()
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 380)
    }
}
