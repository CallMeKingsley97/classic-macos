import Carbon
import Foundation
import os

@MainActor
public final class GlobalHotkeyManager {
    private static let logger = Logger(subsystem: "com.kingsley.classic-macos", category: "Hotkey")
    private static weak var activeInstance: GlobalHotkeyManager?

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private let onTrigger: @MainActor () -> Void

    public init(onTrigger: @escaping @MainActor () -> Void) {
        self.onTrigger = onTrigger
    }

    /// Registers Option + Space as the default global hotkey for Classic Launchpad.
    public func registerDefaultHotkey() {
        unregister()
        Self.activeInstance = self

        var eventSpec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let callback: EventHandlerUPP = { _, _, _ in
            Task { @MainActor in
                GlobalHotkeyManager.activeInstance?.onTrigger()
            }
            return noErr
        }

        let installStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            callback,
            1,
            &eventSpec,
            nil,
            &eventHandlerRef
        )
        guard installStatus == noErr else {
            Self.logger.error("Failed to install Carbon event handler: \(installStatus)")
            return
        }

        let hotKeyID = EventHotKeyID(signature: OSType(0x434D4143), id: 1) // 'CMAC'
        let registerStatus = RegisterEventHotKey(
            UInt32(kVK_Space),
            UInt32(optionKey),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
        if registerStatus != noErr {
            Self.logger.error("Failed to register Option+Space hotkey: \(registerStatus)")
        } else {
            Self.logger.info("Registered Option+Space global hotkey for Launchpad")
        }
    }

    public func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
            self.eventHandlerRef = nil
        }
    }
}
