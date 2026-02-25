import Foundation
import AppKit
import ApplicationServices
import Carbon

enum PasteResult {
    case success
    case noAccessibilityPermission
    case failed
}

struct PasteService {
    func copyToClipboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }

    func pasteClipboardContents() -> PasteResult {
        guard AXIsProcessTrusted() else {
            return .noAccessibilityPermission
        }

        guard let source = CGEventSource(stateID: .combinedSessionState),
              let cmdDown = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_Command), keyDown: true),
              let vDown = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: true),
              let vUp = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: false),
              let cmdUp = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_Command), keyDown: false) else {
            return .failed
        }

        cmdDown.post(tap: .cghidEventTap)
        vDown.flags = .maskCommand
        vDown.post(tap: .cghidEventTap)
        vUp.flags = .maskCommand
        vUp.post(tap: .cghidEventTap)
        cmdUp.post(tap: .cghidEventTap)
        return .success
    }
}
