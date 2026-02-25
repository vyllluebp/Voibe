import Foundation
import Carbon

enum ProviderPreset: String, CaseIterable, Codable, Identifiable {
    case openAI = "OpenAI"
    case mistral = "Mistral"
    case elevenLabs = "ElevenLabs"
    case custom = "Custom"

    var id: String { rawValue }
}

enum ResponseMode: String, CaseIterable, Codable, Identifiable {
    case jsonKeyPath = "JSON key path"
    case plainText = "Plain text"

    var id: String { rawValue }
}

enum OutputBehavior: String, CaseIterable, Codable, Identifiable {
    case pasteAndCopy = "Paste + copy"
    case copyOnly = "Copy only"

    var id: String { rawValue }
}

struct KeyValueItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var key: String = ""
    var value: String = ""

    var isEffectivelyEmpty: Bool {
        key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

struct HotkeyCombination: Codable, Equatable {
    var keyCode: UInt32
    var carbonModifiers: UInt32

    static let `default` = HotkeyCombination(
        keyCode: UInt32(kVK_Space),
        carbonModifiers: UInt32(cmdKey | shiftKey)
    )
}

struct AppSettings: Codable, Equatable {
    var providerPreset: ProviderPreset = .custom
    var endpointURL: String = ""
    var customHeaders: [KeyValueItem] = [KeyValueItem()]
    var audioFieldName: String = "file"
    var extraMultipartFields: [KeyValueItem] = [KeyValueItem(key: "model", value: "")]
    var responseMode: ResponseMode = .jsonKeyPath
    var responseJSONKeyPath: String = "text"
    var outputBehavior: OutputBehavior = .pasteAndCopy
    var timeoutSec: Double = 60
    var maxDurationEnabled: Bool = true
    var maxDurationSec: Double = 60
    var secretHeaderName: String = "Authorization"
    var secretHeaderPrefix: String = "Bearer"
    var hotkey: HotkeyCombination = .default
    var showAccessibilityPrompted: Bool = false

    static let defaults = AppSettings()
}
