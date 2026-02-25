import SwiftUI

struct MenuBarView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(appState.isRecording ? "Stop Dictation" : "Start Dictation") {
                appState.toggleRecordingFromMenu()
            }
            .keyboardShortcut(.space, modifiers: [.command, .shift])

            Text("Hotkey: \(KeyCodeFormatter.string(for: appState.preferencesStore.settings.hotkey))")
                .font(.caption)
                .foregroundStyle(.secondary)

            Divider()

            Button("Journal") {
                openWindow(id: "journal")
            }

            Button("Settings") {
                openWindow(id: "settings")
            }

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding(8)
        .frame(width: 240)
    }
}
