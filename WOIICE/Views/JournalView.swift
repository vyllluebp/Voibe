import SwiftUI
import AppKit

struct JournalView: View {
    @EnvironmentObject private var appState: AppState

    @State private var query: String = ""
    @State private var entries: [JournalEntry] = []
    @State private var selectedEntryID: JournalEntry.ID?

    private var filteredEntries: [JournalEntry] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return entries }

        return entries.filter { entry in
            entry.text.localizedCaseInsensitiveContains(trimmed) ||
            entry.provider.localizedCaseInsensitiveContains(trimmed) ||
            (entry.error?.localizedCaseInsensitiveContains(trimmed) ?? false) ||
            entry.timestamp.localizedCaseInsensitiveContains(trimmed)
        }
    }

    private var selectedEntry: JournalEntry? {
        filteredEntries.first { $0.id == selectedEntryID }
            ?? entries.first { $0.id == selectedEntryID }
            ?? filteredEntries.first
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                TextField("Search", text: $query)
                    .textFieldStyle(.roundedBorder)

                Button("Refresh") {
                    reloadEntries()
                }

                Button("Reveal File") {
                    appState.revealJournalFile()
                }
            }
            .padding()

            Divider()

            HSplitView {
                List(filteredEntries, selection: $selectedEntryID) { entry in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(entry.timestamp)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(entry.status.rawValue.uppercased())
                                .font(.caption2)
                                .foregroundStyle(entry.status == .success ? .green : .red)
                        }

                        Text(entry.text.isEmpty ? (entry.error ?? "(no text)") : entry.text)
                            .lineLimit(2)
                            .font(.system(size: 12))
                    }
                    .tag(entry.id)
                }

                VStack(alignment: .leading, spacing: 8) {
                    if let selectedEntry {
                        Text("Timestamp: \(selectedEntry.timestamp)")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text("Provider: \(selectedEntry.provider)")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if let endpointHost = selectedEntry.endpointHost {
                            Text("Host: \(endpointHost)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        ScrollView {
                            Text(selectedEntry.text.isEmpty ? (selectedEntry.error ?? "") : selectedEntry.text)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .textSelection(.enabled)
                                .padding(.vertical, 4)
                        }

                        HStack {
                            Button("Copy Entry") {
                                let pasteboard = NSPasteboard.general
                                pasteboard.clearContents()
                                pasteboard.setString(selectedEntry.text, forType: .string)
                            }

                            Spacer()
                        }
                    } else {
                        Text("No journal entries")
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
            }
        }
        .frame(minWidth: 860, minHeight: 560)
        .onAppear {
            reloadEntries()
            if selectedEntryID == nil {
                selectedEntryID = entries.first?.id
            }
        }
    }

    private func reloadEntries() {
        entries = appState.journalStore.loadEntries()
        if selectedEntryID == nil {
            selectedEntryID = entries.first?.id
        }
    }
}
