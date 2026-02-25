import SwiftUI
import Carbon

struct HotkeyCaptureField: View {
    @Binding var hotkey: HotkeyCombination

    @State private var isCapturing = false
    @State private var monitor: Any?

    var body: some View {
        HStack(spacing: 10) {
            Text(KeyCodeFormatter.string(for: hotkey))
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.secondary.opacity(0.12))
                .cornerRadius(6)

            Button(isCapturing ? "Press Hotkey…" : "Change") {
                if isCapturing {
                    stopCapture()
                } else {
                    startCapture()
                }
            }

            if isCapturing {
                Text("Use Command/Shift/Option/Control")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .onDisappear {
            stopCapture()
        }
    }

    private func startCapture() {
        isCapturing = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let modifiers = carbonModifiers(from: event.modifierFlags)
            guard modifiers != 0 else { return nil }

            hotkey = HotkeyCombination(keyCode: UInt32(event.keyCode), carbonModifiers: modifiers)
            stopCapture()
            return nil
        }
    }

    private func stopCapture() {
        isCapturing = false
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
    }

    private func carbonModifiers(from flags: NSEvent.ModifierFlags) -> UInt32 {
        var value: UInt32 = 0
        if flags.contains(.command) { value |= UInt32(cmdKey) }
        if flags.contains(.shift) { value |= UInt32(shiftKey) }
        if flags.contains(.option) { value |= UInt32(optionKey) }
        if flags.contains(.control) { value |= UInt32(controlKey) }
        return value
    }
}
