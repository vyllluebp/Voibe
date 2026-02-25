import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var appState: AppState

    private var settingsBinding: Binding<AppSettings> {
        Binding(
            get: { appState.preferencesStore.settings },
            set: { appState.preferencesStore.settings = $0 }
        )
    }

    var body: some View {
        let settings = settingsBinding

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                GroupBox("Provider") {
                    VStack(alignment: .leading, spacing: 10) {
                        Picker("Preset", selection: settings.providerPreset) {
                            ForEach(ProviderPreset.allCases) { preset in
                                Text(preset.rawValue).tag(preset)
                            }
                        }

                        Button("Apply Preset Defaults") {
                            appState.preferencesStore.applyPreset(settings.wrappedValue.providerPreset)
                        }

                        TextField("Endpoint URL", text: settings.endpointURL)
                            .textFieldStyle(.roundedBorder)

                        HStack {
                            TextField("Audio multipart field", text: settings.audioFieldName)
                                .textFieldStyle(.roundedBorder)
                            Text("Method: POST")
                                .foregroundStyle(.secondary)
                        }

                        KeyValueListEditor(title: "Headers", items: settings.customHeaders)
                        KeyValueListEditor(title: "Extra multipart fields", items: settings.extraMultipartFields)

                        Picker("Response parsing", selection: settings.responseMode) {
                            ForEach(ResponseMode.allCases) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }

                        if settings.wrappedValue.responseMode == .jsonKeyPath {
                            TextField("JSON key path (e.g. text or data.text)", text: settings.responseJSONKeyPath)
                                .textFieldStyle(.roundedBorder)
                        }

                        HStack {
                            TextField("Secret header name", text: settings.secretHeaderName)
                                .textFieldStyle(.roundedBorder)
                            TextField("Secret prefix", text: settings.secretHeaderPrefix)
                                .textFieldStyle(.roundedBorder)
                        }

                        HStack {
                            Button("Validate Provider") {
                                appState.testProviderConfiguration()
                            }
                            Text(appState.providerValidationMessage)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                GroupBox("Security") {
                    VStack(alignment: .leading, spacing: 10) {
                        SecureField("API secret (stored in Keychain)", text: $appState.apiSecretDraft)
                            .textFieldStyle(.roundedBorder)

                        Button("Save API Secret") {
                            appState.saveSecretFromDraft()
                        }
                    }
                }

                GroupBox("Hotkey & Output") {
                    VStack(alignment: .leading, spacing: 10) {
                        HotkeyCaptureField(hotkey: settings.hotkey)

                        Picker("Output behavior", selection: settings.outputBehavior) {
                            ForEach(OutputBehavior.allCases) { behavior in
                                Text(behavior.rawValue).tag(behavior)
                            }
                        }

                        HStack {
                            Text("Request timeout")
                            Slider(value: settings.timeoutSec, in: 10...120, step: 1)
                            Text("\(Int(settings.wrappedValue.timeoutSec))s")
                                .frame(width: 42, alignment: .trailing)
                        }

                        Toggle("Enable max recording duration", isOn: settings.maxDurationEnabled)
                        if settings.wrappedValue.maxDurationEnabled {
                            HStack {
                                Slider(value: settings.maxDurationSec, in: 5...300, step: 1)
                                Text("\(Int(settings.wrappedValue.maxDurationSec))s")
                                    .frame(width: 48, alignment: .trailing)
                            }
                        }
                    }
                }

                GroupBox("Permissions") {
                    VStack(alignment: .leading, spacing: 10) {
                        let micStatus = appState.permissions.microphoneState()
                        Text("Microphone: \(describeMicrophone(micStatus))")
                            .foregroundStyle(micStatus == .granted ? .green : .red)

                        Button("Open Microphone Settings") {
                            appState.openMicrophoneSettings()
                        }

                        let hasAccessibility = appState.accessibilityGranted()
                        Text("Accessibility (for paste): \(hasAccessibility ? "Granted" : "Missing")")
                            .foregroundStyle(hasAccessibility ? .green : .orange)

                        HStack {
                            Button("Open Accessibility Settings") {
                                appState.openAccessibilitySettings()
                            }

                            if !hasAccessibility {
                                Button("Prompt for Accessibility") {
                                    appState.promptAccessibilityIfNeeded()
                                }
                            }
                        }

                        if !hasAccessibility {
                            Text("If Accessibility is disabled, dictation still copies to clipboard and does not crash.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                GroupBox("Journal") {
                    VStack(alignment: .leading, spacing: 8) {
                        Button("Reveal journal.ndjson") {
                            appState.revealJournalFile()
                        }
                    }
                }

                GroupBox("Debug") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Last HTTP status: \(appState.lastHTTPStatus.map(String.init) ?? "n/a")")
                        Text("Last error: \(appState.lastErrorMessage.isEmpty ? "none" : appState.lastErrorMessage)")
                            .foregroundStyle(.secondary)
                    }
                    .font(.caption)
                }
            }
            .padding()
        }
        .frame(minWidth: 740, minHeight: 760)
    }

    private func describeMicrophone(_ state: MicrophonePermissionState) -> String {
        switch state {
        case .granted: return "Granted"
        case .notDetermined: return "Not determined"
        case .denied: return "Denied"
        case .restricted: return "Restricted"
        }
    }
}

private struct KeyValueListEditor: View {
    let title: String
    @Binding var items: [KeyValueItem]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            ForEach($items) { $item in
                HStack {
                    TextField("Key", text: $item.key)
                        .textFieldStyle(.roundedBorder)
                    TextField("Value", text: $item.value)
                        .textFieldStyle(.roundedBorder)
                    Button("-") {
                        remove(item.id)
                    }
                    .buttonStyle(.bordered)
                }
            }

            Button("Add Row") {
                items.append(KeyValueItem())
            }
            .buttonStyle(.bordered)
        }
    }

    private func remove(_ id: UUID) {
        items.removeAll { $0.id == id }
        if items.isEmpty {
            items.append(KeyValueItem())
        }
    }
}
