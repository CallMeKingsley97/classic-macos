import AppKit
import ApplicationServices
import Foundation
import os

@MainActor
public final class AccessibilityService {
    private static let logger = Logger(subsystem: "com.kingsley.classic-macos", category: "Accessibility")

    public init() {}

    public func isTrusted(prompt: Bool = false) -> Bool {
        if prompt {
            let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
            return AXIsProcessTrustedWithOptions(options)
        }
        return AXIsProcessTrusted()
    }

    public func openAccessibilitySettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    public func inspectFrontmostWindowTrafficLights() -> TrackedTrafficLights? {
        guard isTrusted(prompt: false) else { return nil }
        guard let frontApp = NSWorkspace.shared.frontmostApplication else { return nil }
        let ownPID = ProcessInfo.processInfo.processIdentifier
        guard frontApp.processIdentifier != ownPID else { return nil }

        let appElement = AXUIElementCreateApplication(frontApp.processIdentifier)
        guard let focusedWindow = copyElementAttribute(appElement, attribute: kAXFocusedWindowAttribute) else {
            return nil
        }

        var buttonElements: [TrafficLightKind: AXUIElement] = [:]
        var buttonFrames: [TrafficLightButtonFrame] = []

        if let closeBtn = copyElementAttribute(focusedWindow, attribute: kAXCloseButtonAttribute),
           let rect = copyFrame(of: closeBtn) {
            buttonElements[.close] = closeBtn
            buttonFrames.append(TrafficLightButtonFrame(kind: .close, axFrame: rect))
        }

        if let minBtn = copyElementAttribute(focusedWindow, attribute: kAXMinimizeButtonAttribute),
           let rect = copyFrame(of: minBtn) {
            buttonElements[.minimize] = minBtn
            buttonFrames.append(TrafficLightButtonFrame(kind: .minimize, axFrame: rect))
        }

        let zoomBtn = copyElementAttribute(focusedWindow, attribute: kAXFullScreenButtonAttribute)
            ?? copyElementAttribute(focusedWindow, attribute: kAXZoomButtonAttribute)
        if let zoomBtn, let rect = copyFrame(of: zoomBtn) {
            buttonElements[.zoom] = zoomBtn
            buttonFrames.append(TrafficLightButtonFrame(kind: .zoom, axFrame: rect))
        }

        guard !buttonFrames.isEmpty else { return nil }
        guard let primaryHeight = NSScreen.screens.first?.frame.height else { return nil }
        guard let overlayFrame = TrafficLightGeometry.overlayFrame(
            for: buttonFrames,
            primaryScreenHeight: primaryHeight,
            padding: 2
        ) else {
            return nil
        }

        let sortedFrames = buttonFrames.sorted { $0.axFrame.minX < $1.axFrame.minX }
        let diameter = max(12, min(16, sortedFrames.first?.axFrame.height ?? 12))
        let spacing: CGFloat
        if sortedFrames.count >= 2 {
            spacing = max(4, sortedFrames[1].axFrame.minX - sortedFrames[0].axFrame.maxX)
        } else {
            spacing = 8
        }

        return TrackedTrafficLights(
            ownerPID: frontApp.processIdentifier,
            overlayFrame: overlayFrame,
            buttons: buttonElements,
            buttonDiameter: diameter,
            buttonSpacing: spacing
        )
    }

    public func press(_ element: AXUIElement) {
        let result = AXUIElementPerformAction(element, kAXPressAction as CFString)
        if result != .success {
            Self.logger.warning("AXUIElementPerformAction failed with code \(result.rawValue)")
        }
    }

    private func copyElementAttribute(_ element: AXUIElement, attribute: String) -> AXUIElement? {
        var value: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
        guard status == .success, let value else { return nil }
        guard CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    private func copyFrame(of element: AXUIElement) -> CGRect? {
        var posRef: CFTypeRef?
        var sizeRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &posRef) == .success,
              AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &sizeRef) == .success,
              let posRef, let sizeRef,
              CFGetTypeID(posRef) == AXValueGetTypeID(),
              CFGetTypeID(sizeRef) == AXValueGetTypeID() else {
            return nil
        }

        var point = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(posRef as! AXValue, .cgPoint, &point),
              AXValueGetValue(sizeRef as! AXValue, .cgSize, &size),
              size.width > 0, size.height > 0 else {
            return nil
        }
        return CGRect(origin: point, size: size)
    }
}
