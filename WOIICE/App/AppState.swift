import Foundation
import Combine
import AppKit

@MainActor
final class AppState: ObservableObject {
    @Published private(set) var isRecording = false
    @Published private(set) var isTranscribing = false
    @Published var lastErrorMessage: String = ""
    @Published var lastHTTPStatus: Int?
    @Published var providerValidationMessage: String = ""
    @Published var apiSecretDraft: String = ""

    let preferencesStore: PreferencesStore
    let journalStore: JournalStore
    let permissions = PermissionsHelper()

    private let keychainStore: KeychainStore
    private let hotkeyService: HotkeyService
    private let recorder: AudioRecorderService
    private let levelMeter: LevelMeter
    private let transcriptionClient: TranscriptionClient
    private let pasteService: PasteService
    private let overlayManager: OverlayManager
    private let toastManager: ToastManager

    private var settingsCancellable: AnyCancellable?
    private var activeRecordingDuration: TimeInterval = 0

    init(
        preferencesStore: PreferencesStore = PreferencesStore(),
        keychainStore: KeychainStore = KeychainStore(),
        hotkeyService: HotkeyService = HotkeyService(),
        recorder: AudioRecorderService = AudioRecorderService(),
        levelMeter: LevelMeter = LevelMeter(),
        transcriptionClient: TranscriptionClient = TranscriptionClient(),
        pasteService: PasteService = PasteService(),
        journalStore: JournalStore = JournalStore(),
        overlayManager: OverlayManager? = nil,
        toastManager: ToastManager? = nil
    ) {
        self.preferencesStore = preferencesStore
        self.keychainStore = keychainStore
        self.hotkeyService = hotkeyService
        self.recorder = recorder
        self.levelMeter = levelMeter
        self.transcriptionClient = transcriptionClient
        self.pasteService = pasteService
        self.journalStore = journalStore
        self.overlayManager = overlayManager ?? OverlayManager()
        self.toastManager = toastManager ?? ToastManager()

        apiSecretDraft = keychainStore.get(.apiSecret) ?? ""

        recorder.onLevelUpdate = { [weak self] level, elapsed in
            Task { @MainActor in
                guard let self else { return }
                let smoothed = self.levelMeter.process(level: level)
                self.overlayManager.showRecording(level: smoothed, elapsedSec: elapsed)
            }
        }

        recorder.onAutoStopped = { [weak self] in
            Task { @MainActor in
                guard let self, self.isRecording else { return }
                await self.stopRecordingAndTranscribe()
            }
        }

        hotkeyService.onHotkeyPressed = { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                await self.toggleRecordingFromHotkey()
            }
        }

        settingsCancellable = preferencesStore.$settings.sink { [weak self] _ in
            self?.registerHotkey()
        }

        registerHotkey()
    }

    func saveSecretFromDraft() {
        let trimmed = apiSecretDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            keychainStore.delete(.apiSecret)
            return
        }

        do {
            try keychainStore.set(trimmed, for: .apiSecret)
        } catch {
            lastErrorMessage = error.localizedDescription
            toastManager.show(message: "Failed to save API secret")
        }
    }

    func testProviderConfiguration() {
        providerValidationMessage = validateCurrentSettings() ?? "Configuration looks valid."
    }

    func revealJournalFile() {
        let url = journalStore.journalFileURL
        let directory = url.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: directory.path) {
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            FileManager.default.createFile(atPath: url.path, contents: nil)
        }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func toggleRecordingFromMenu() {
        Task { @MainActor in
            await toggleRecordingFromHotkey()
        }
    }

    func openMicrophoneSettings() {
        permissions.openMicrophoneSettings()
    }

    func openAccessibilitySettings() {
        permissions.openAccessibilitySettings()
    }

    func accessibilityGranted() -> Bool {
        permissions.accessibilityGranted()
    }

    func promptAccessibilityIfNeeded() {
        _ = permissions.accessibilityGranted(promptIfNeeded: true)
    }

    private func registerHotkey() {
        do {
            try hotkeyService.register(preferencesStore.settings.hotkey)
        } catch {
            lastErrorMessage = "Hotkey registration failed"
            toastManager.show(message: "Could not register global hotkey")
        }
    }

    private func toggleRecordingFromHotkey() async {
        if isRecording {
            await stopRecordingAndTranscribe()
        } else {
            await startRecording()
        }
    }

    private func startRecording() async {
        if isTranscribing { return }

        switch permissions.microphoneState() {
        case .granted:
            break
        case .notDetermined:
            let granted = await permissions.requestMicrophoneAccess()
            if !granted {
                await recordImmediateError("Microphone permission denied")
                toastManager.show(message: "Microphone permission denied")
                return
            }
        case .denied, .restricted:
            await recordImmediateError("Microphone permission missing")
            toastManager.show(message: "Enable microphone access in System Settings")
            return
        }

        do {
            levelMeter.reset()
            let settings = preferencesStore.settings
            let maxDuration = settings.maxDurationEnabled ? settings.maxDurationSec : nil
            _ = try recorder.start(maxDurationSec: maxDuration)
            activeRecordingDuration = 0
            isRecording = true
            NSSound.beep()
            overlayManager.showRecording(level: 0, elapsedSec: 0)
        } catch {
            lastErrorMessage = error.localizedDescription
            await recordImmediateError("Failed to start recording: \(error.localizedDescription)")
            toastManager.show(message: "Could not start recording")
        }
    }

    private func stopRecordingAndTranscribe() async {
        guard isRecording else { return }

        isRecording = false

        let result: RecordingResult
        do {
            result = try recorder.stop()
            activeRecordingDuration = result.duration
        } catch {
            overlayManager.hide()
            lastErrorMessage = error.localizedDescription
            await recordImmediateError("Failed to stop recording: \(error.localizedDescription)")
            toastManager.show(message: "Failed to stop recording")
            return
        }

        NSSound.beep()
        isTranscribing = true

        let showTranscribingTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard let self, self.isTranscribing else { return }
                self.overlayManager.showTranscribing()
            }
        }

        let settings = preferencesStore.settings
        let secret = keychainStore.get(.apiSecret)

        do {
            let response = try await transcriptionClient.transcribe(
                audioFileURL: result.fileURL,
                settings: settings,
                secret: secret
            )

            showTranscribingTask.cancel()
            lastHTTPStatus = response.statusCode
            await handleOutput(text: response.text)
            await appendJournal(
                text: response.text,
                duration: result.duration,
                status: .success,
                error: nil
            )
        } catch {
            showTranscribingTask.cancel()
            lastErrorMessage = error.localizedDescription
            await appendJournal(
                text: "",
                duration: result.duration,
                status: .error,
                error: error.localizedDescription
            )
            toastManager.show(message: "Transcription failed")
        }

        try? FileManager.default.removeItem(at: result.fileURL)
        isTranscribing = false
        overlayManager.hide()
    }

    private func handleOutput(text: String) async {
        pasteService.copyToClipboard(text)

        let settings = preferencesStore.settings
        guard settings.outputBehavior == .pasteAndCopy else {
            toastManager.show(message: "Copied to clipboard")
            return
        }

        switch pasteService.pasteClipboardContents() {
        case .success:
            break
        case .noAccessibilityPermission:
            toastManager.show(message: "Accessibility missing. Copied to clipboard")

            if !preferencesStore.settings.showAccessibilityPrompted {
                var updated = preferencesStore.settings
                updated.showAccessibilityPrompted = true
                preferencesStore.settings = updated
                permissions.openAccessibilitySettings()
            }
        case .failed:
            toastManager.show(message: "Paste failed. Copied to clipboard")
        }
    }

    private func validateCurrentSettings() -> String? {
        let settings = preferencesStore.settings

        guard !settings.endpointURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let url = URL(string: settings.endpointURL),
              let scheme = url.scheme?.lowercased() else {
            return "Endpoint URL is required"
        }

        if scheme != "https" {
            return "Endpoint must be HTTPS."
        }

        let fieldName = settings.audioFieldName.trimmingCharacters(in: .whitespacesAndNewlines)
        if fieldName.isEmpty {
            return "Audio field name cannot be empty"
        }

        if settings.responseMode == .jsonKeyPath {
            let keyPath = settings.responseJSONKeyPath.trimmingCharacters(in: .whitespacesAndNewlines)
            if keyPath.isEmpty {
                return "JSON key path cannot be empty"
            }
        }

        return nil
    }

    private func appendJournal(text: String, duration: Double, status: JournalEntry.Status, error: String?) async {
        let settings = preferencesStore.settings
        let endpointHost = URL(string: settings.endpointURL)?.host

        let entry = journalStore.makeEntry(
            durationSec: duration,
            provider: settings.providerPreset.rawValue,
            endpointHost: endpointHost,
            text: text,
            status: status,
            error: error
        )

        do {
            try journalStore.append(entry)
        } catch {
            lastErrorMessage = "Failed to write journal"
        }
    }

    private func recordImmediateError(_ message: String) async {
        await appendJournal(
            text: "",
            duration: activeRecordingDuration,
            status: .error,
            error: message
        )
    }
}
