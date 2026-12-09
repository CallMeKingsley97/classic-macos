import ApplicationServices
import CoreGraphics
import Foundation

public enum TrafficLightKind: String, CaseIterable, Sendable {
    case close
    case minimize
    case zoom
}

public struct TrafficLightButtonFrame: Equatable, Sendable {
    public let kind: TrafficLightKind
    public let axFrame: CGRect

    public init(kind: TrafficLightKind, axFrame: CGRect) {
        self.kind = kind
        self.axFrame = axFrame
    }
}

public enum TrafficLightGeometry {
    /// Converts a rectangle from Accessibility coordinates (top-left origin on primary display)
    /// into AppKit global screen coordinates (bottom-left origin on primary display).
    public static func axRectToAppKitRect(_ axRect: CGRect, primaryScreenHeight: CGFloat) -> CGRect {
        let appKitY = primaryScreenHeight - axRect.origin.y - axRect.height
        return CGRect(
            x: axRect.origin.x,
            y: appKitY,
            width: axRect.width,
            height: axRect.height
        )
    }

    /// Computes a slightly padded union frame in AppKit coordinates covering all traffic light buttons.
    public static func overlayFrame(
        for buttons: [TrafficLightButtonFrame],
        primaryScreenHeight: CGFloat,
        padding: CGFloat = 2
    ) -> CGRect? {
        guard let first = buttons.first else { return nil }
        let unionAX = buttons.dropFirst().reduce(first.axFrame) { partial, item in
            partial.union(item.axFrame)
        }
        guard unionAX.width > 0, unionAX.height > 0 else { return nil }
        let paddedAX = unionAX.insetBy(dx: -padding, dy: -padding)
        return axRectToAppKitRect(paddedAX, primaryScreenHeight: primaryScreenHeight)
    }
}

public struct TrackedTrafficLights {
    public let ownerPID: pid_t
    public let overlayFrame: CGRect
    public let buttons: [TrafficLightKind: AXUIElement]
    public let buttonDiameter: CGFloat
    public let buttonSpacing: CGFloat

    public init(
        ownerPID: pid_t,
        overlayFrame: CGRect,
        buttons: [TrafficLightKind: AXUIElement],
        buttonDiameter: CGFloat,
        buttonSpacing: CGFloat
    ) {
        self.ownerPID = ownerPID
        self.overlayFrame = overlayFrame
        self.buttons = buttons
        self.buttonDiameter = buttonDiameter
        self.buttonSpacing = buttonSpacing
    }
}
