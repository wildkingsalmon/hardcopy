import AppKit
import Carbon

final class HotkeyManager {
    var onHotkeyPressed: (() -> Void)?

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?

    private static var instance: HotkeyManager?

    deinit {
        stop()
    }

    func start() {
        // Store instance for C callback
        HotkeyManager.instance = self

        // Define the hotkey: Cmd+Shift+H
        var hotKeyID = EventHotKeyID()
        hotKeyID.signature = OSType(0x48435059) // "HCPY" in hex
        hotKeyID.id = 1

        // Install Carbon event handler
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let handlerCallback: EventHandlerUPP = { _, event, _ -> OSStatus in
            guard let event = event else { return OSStatus(eventNotHandledErr) }

            var hotKeyID = EventHotKeyID()
            let err = GetEventParameter(
                event,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hotKeyID
            )

            if err == noErr && hotKeyID.id == 1 {
                DispatchQueue.main.async {
                    HotkeyManager.instance?.onHotkeyPressed?()
                }
            }

            return noErr
        }

        InstallEventHandler(
            GetApplicationEventTarget(),
            handlerCallback,
            1,
            &eventType,
            nil,
            &eventHandlerRef
        )

        // Register hotkey: Cmd+Shift+Space
        // Key code 49 = Space, cmdKey = 256, shiftKey = 512
        let modifiers: UInt32 = UInt32(cmdKey | shiftKey)
        let keyCode: UInt32 = 49

        let status = RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        if status == noErr {
            print("Hotkey ⌘⇧Space registered successfully")
        } else {
            print("Failed to register hotkey: \(status)")
        }
    }

    func stop() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }

        if let handler = eventHandlerRef {
            RemoveEventHandler(handler)
            eventHandlerRef = nil
        }

        HotkeyManager.instance = nil
    }
}
