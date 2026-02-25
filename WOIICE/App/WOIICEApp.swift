import SwiftUI

@main
struct WOIICEApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        MenuBarExtra("WOIICE", systemImage: appState.isRecording ? "mic.fill.badge.plus" : "mic") {
            MenuBarView()
                .environmentObject(appState)
        }

        WindowGroup("Settings", id: "settings") {
            SettingsView()
                .environmentObject(appState)
        }

        WindowGroup("Journal", id: "journal") {
            JournalView()
                .environmentObject(appState)
        }
    }
}
