import Foundation
import Carbon

final class HotkeyService {
    enum HotkeyError: Error {
        case registrationFailed(OSStatus)
        case handlerInstallFailed(OSStatus)
    }

    var onHotkeyPressed: (() -> Void)?

    private var hotkeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private var currentHotkeyID = EventHotKeyID(signature: OSType(0x564f4942), id: 1)

    deinit {
        unregister()
    }

    func register(_ hotkey: HotkeyCombination) throws {
        unregister()

        var eventSpec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let installStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            hotkeyHandler,
            1,
            &eventSpec,
            UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque()),
            &eventHandlerRef
        )

        guard installStatus == noErr else {
            throw HotkeyError.handlerInstallFailed(installStatus)
        }

        var hotkeyRef: EventHotKeyRef?
        let registerStatus = RegisterEventHotKey(
            hotkey.keyCode,
            hotkey.carbonModifiers,
            currentHotkeyID,
            GetApplicationEventTarget(),
            0,
            &hotkeyRef
        )

        guard registerStatus == noErr, let hotkeyRef else {
            unregister()
            throw HotkeyError.registrationFailed(registerStatus)
        }

        self.hotkeyRef = hotkeyRef
    }

    func unregister() {
        if let hotkeyRef {
            UnregisterEventHotKey(hotkeyRef)
            self.hotkeyRef = nil
        }

        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
            self.eventHandlerRef = nil
        }
    }

    fileprivate func handleEvent(_ event: EventRef?) -> OSStatus {
        guard let event else { return OSStatus(eventNotHandledErr) }

        var hotKeyID = EventHotKeyID()
        let status = GetEventParameter(
            event,
            EventParamName(kEventParamDirectObject),
            EventParamType(typeEventHotKeyID),
            nil,
            MemoryLayout<EventHotKeyID>.size,
            nil,
            &hotKeyID
        )

        guard status == noErr else { return status }

        if hotKeyID.signature == currentHotkeyID.signature, hotKeyID.id == currentHotkeyID.id {
            onHotkeyPressed?()
            return noErr
        }

        return OSStatus(eventNotHandledErr)
    }
}

private let hotkeyHandler: EventHandlerUPP = { _, event, userData in
    guard let userData else { return OSStatus(eventNotHandledErr) }
    let service = Unmanaged<HotkeyService>.fromOpaque(userData).takeUnretainedValue()
    return service.handleEvent(event)
}
