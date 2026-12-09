import AppKit
import SwiftUI

private final class TrafficLightOverlayPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor
public final class TrafficLightsCoordinator {
    private let accessibilityService: AccessibilityService
    private let settings: AppSettings
    private var panel: TrafficLightOverlayPanel?
    private var pollTimer: Timer?
    private var currentTracked: TrackedTrafficLights?
    private var workspaceObservers: [NSObjectProtocol] = []

    public init(accessibilityService: AccessibilityService, settings: AppSettings) {
        self.accessibilityService = accessibilityService
        self.settings = settings
    }

    public func start() {
        stop()
        guard settings.isTrafficLightsEnabled else { return }

        let center = NSWorkspace.shared.notificationCenter
        let activateObserver = center.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
        workspaceObservers.append(activateObserver)

        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
        refresh()
    }

    public func stop() {
        pollTimer?.invalidate()
        pollTimer = nil

        let center = NSWorkspace.shared.notificationCenter
        for observer in workspaceObservers {
            center.removeObserver(observer)
        }
        workspaceObservers.removeAll()

        panel?.orderOut(nil)
        currentTracked = nil
    }

    public func refresh() {
        guard settings.isTrafficLightsEnabled else {
            panel?.orderOut(nil)
            return
        }

        guard let tracked = accessibilityService.inspectFrontmostWindowTrafficLights() else {
            panel?.orderOut(nil)
            currentTracked = nil
            return
        }

        let needsContentUpdate =
            currentTracked?.ownerPID != tracked.ownerPID
            || currentTracked?.buttonDiameter != tracked.buttonDiameter
            || currentTracked?.buttonSpacing != tracked.buttonSpacing
            || currentTracked?.buttons.keys.count != tracked.buttons.keys.count

        currentTracked = tracked
        let overlay = ensurePanel(frame: tracked.overlayFrame)

        if overlay.frame != tracked.overlayFrame {
            overlay.setFrame(tracked.overlayFrame, display: true)
        }

        if needsContentUpdate || overlay.contentView == nil {
            let availableKinds = Set(tracked.buttons.keys)
            let view = ClassicTrafficLightsView(
                diameter: tracked.buttonDiameter,
                spacing: tracked.buttonSpacing,
                isActive: true,
                alwaysShowGlyphs: settings.showButtonGlyphsAlways,
                availableKinds: availableKinds
            ) { [weak self] kind in
                guard let self, let btn = self.currentTracked?.buttons[kind] else { return }
                self.accessibilityService.press(btn)
            }
            overlay.contentView = NSHostingView(rootView: view)
        }

        if !overlay.isVisible {
            overlay.orderFrontRegardless()
        }
    }

    private func ensurePanel(frame: CGRect) -> TrafficLightOverlayPanel {
        if let panel {
            return panel
        }
        let newPanel = TrafficLightOverlayPanel(
            contentRect: frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        newPanel.isOpaque = false
        newPanel.backgroundColor = .clear
        newPanel.hasShadow = false
        newPanel.level = .floating
        newPanel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        newPanel.ignoresMouseEvents = false
        newPanel.hidesOnDeactivate = false
        self.panel = newPanel
        return newPanel
    }
}
