import AppKit
import SwiftUI

private final class LaunchpadPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@MainActor
public final class LaunchpadWindowController {
    private var panel: LaunchpadPanel?
    private var scrollMonitor: Any?
    private var accumulatedScrollX: CGFloat = 0
    private var lastPageTurnTime: TimeInterval = 0
    public let viewModel: LaunchpadViewModel

    public var isVisible: Bool {
        panel?.isVisible ?? false
    }

    public init(settings: AppSettings) {
        self.viewModel = LaunchpadViewModel(
            columns: settings.launchpadColumns,
            rows: settings.launchpadRows
        )
    }

    public func toggle() {
        if isVisible {
            hide()
        } else {
            show()
        }
    }

    public func show() {
        if viewModel.allApps.isEmpty {
            viewModel.reloadApplications()
        }
        viewModel.searchText = ""

        let targetScreen = NSScreen.screens.first(where: { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) })
            ?? NSScreen.main
            ?? NSScreen.screens.first
        guard let screen = targetScreen else { return }

        if panel == nil {
            let newPanel = LaunchpadPanel(
                contentRect: screen.frame,
                styleMask: [.borderless, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            newPanel.isOpaque = false
            newPanel.backgroundColor = .clear
            newPanel.hasShadow = false
            newPanel.level = .screenSaver
            newPanel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
            newPanel.isMovable = false
            newPanel.hidesOnDeactivate = false

            let rootView = LaunchpadView(viewModel: viewModel) { [weak self] in
                self?.hide()
            }
            newPanel.contentView = NSHostingView(rootView: rootView)
            self.panel = newPanel
        }

        guard let panel else { return }
        panel.setFrame(screen.frame, display: true)
        panel.alphaValue = 0
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        installScrollMonitor()

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.18
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
        }
    }

    public func hide() {
        removeScrollMonitor()
        guard let panel, panel.isVisible else { return }
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.14
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak panel] in
            Task { @MainActor in
                panel?.orderOut(nil)
            }
        })
    }

    private func installScrollMonitor() {
        removeScrollMonitor()
        accumulatedScrollX = 0
        scrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            self?.handleScrollEvent(event)
            return event
        }
    }

    private func removeScrollMonitor() {
        if let scrollMonitor {
            NSEvent.removeMonitor(scrollMonitor)
            self.scrollMonitor = nil
        }
        accumulatedScrollX = 0
    }

    private func handleScrollEvent(_ event: NSEvent) {
        guard isVisible else { return }
        // Ignore momentum phase so one swipe turns at most one page.
        if !event.momentumPhase.isEmpty {
            return
        }
        if event.phase == .began || event.phase == .mayBegin {
            accumulatedScrollX = 0
        }

        let delta = abs(event.scrollingDeltaX) >= abs(event.scrollingDeltaY)
            ? event.scrollingDeltaX
            : event.scrollingDeltaY

        accumulatedScrollX += delta

        let now = ProcessInfo.processInfo.systemUptime
        let threshold: CGFloat = event.hasPreciseScrollingDeltas ? 42 : 2
        let cooldown: TimeInterval = 0.28

        guard abs(accumulatedScrollX) >= threshold, now - lastPageTurnTime >= cooldown else {
            return
        }

        if accumulatedScrollX < 0 {
            viewModel.nextPage()
        } else {
            viewModel.previousPage()
        }
        accumulatedScrollX = 0
        lastPageTurnTime = now
    }

    public func reloadApplications() {
        viewModel.reloadApplications()
    }
}
