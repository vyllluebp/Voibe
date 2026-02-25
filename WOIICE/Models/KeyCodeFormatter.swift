import Foundation
import Carbon

struct KeyCodeFormatter {
    static func string(for hotkey: HotkeyCombination) -> String {
        var parts: [String] = []
        if (hotkey.carbonModifiers & UInt32(cmdKey)) != 0 { parts.append("⌘") }
        if (hotkey.carbonModifiers & UInt32(shiftKey)) != 0 { parts.append("⇧") }
        if (hotkey.carbonModifiers & UInt32(optionKey)) != 0 { parts.append("⌥") }
        if (hotkey.carbonModifiers & UInt32(controlKey)) != 0 { parts.append("⌃") }

        parts.append(keyName(for: Int(hotkey.keyCode)))
        return parts.joined()
    }

    private static func keyName(for keyCode: Int) -> String {
        switch keyCode {
        case kVK_Space: return "Space"
        case kVK_Return: return "Return"
        case kVK_Tab: return "Tab"
        case kVK_Delete: return "Delete"
        case kVK_Escape: return "Esc"
        case kVK_ANSI_A...kVK_ANSI_Z:
            return letterFromANSIKeyCode(keyCode)
        case kVK_ANSI_0...kVK_ANSI_9:
            return numberFromANSIKeyCode(keyCode)
        default:
            return "Key\(keyCode)"
        }
    }

    private static func letterFromANSIKeyCode(_ keyCode: Int) -> String {
        let mapping: [Int: String] = [
            kVK_ANSI_A: "A", kVK_ANSI_B: "B", kVK_ANSI_C: "C", kVK_ANSI_D: "D",
            kVK_ANSI_E: "E", kVK_ANSI_F: "F", kVK_ANSI_G: "G", kVK_ANSI_H: "H",
            kVK_ANSI_I: "I", kVK_ANSI_J: "J", kVK_ANSI_K: "K", kVK_ANSI_L: "L",
            kVK_ANSI_M: "M", kVK_ANSI_N: "N", kVK_ANSI_O: "O", kVK_ANSI_P: "P",
            kVK_ANSI_Q: "Q", kVK_ANSI_R: "R", kVK_ANSI_S: "S", kVK_ANSI_T: "T",
            kVK_ANSI_U: "U", kVK_ANSI_V: "V", kVK_ANSI_W: "W", kVK_ANSI_X: "X",
            kVK_ANSI_Y: "Y", kVK_ANSI_Z: "Z"
        ]
        return mapping[keyCode] ?? "Key\(keyCode)"
    }

    private static func numberFromANSIKeyCode(_ keyCode: Int) -> String {
        let mapping: [Int: String] = [
            kVK_ANSI_0: "0", kVK_ANSI_1: "1", kVK_ANSI_2: "2", kVK_ANSI_3: "3", kVK_ANSI_4: "4",
            kVK_ANSI_5: "5", kVK_ANSI_6: "6", kVK_ANSI_7: "7", kVK_ANSI_8: "8", kVK_ANSI_9: "9"
        ]
        return mapping[keyCode] ?? "Key\(keyCode)"
    }
}
