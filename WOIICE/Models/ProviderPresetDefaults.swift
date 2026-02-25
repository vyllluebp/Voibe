import Foundation

struct ProviderPresetDefaults {
    static func apply(_ preset: ProviderPreset, to settings: inout AppSettings) {
        settings.providerPreset = preset
        switch preset {
        case .openAI:
            settings.endpointURL = "https://api.openai.com/v1/audio/transcriptions"
            settings.audioFieldName = "file"
            settings.extraMultipartFields = [
                KeyValueItem(key: "model", value: "gpt-4o-mini-transcribe")
            ]
            settings.responseMode = .jsonKeyPath
            settings.responseJSONKeyPath = "text"
            settings.secretHeaderName = "Authorization"
            settings.secretHeaderPrefix = "Bearer"
        case .mistral:
            settings.endpointURL = "https://api.mistral.ai/v1/audio/transcriptions"
            settings.audioFieldName = "file"
            settings.extraMultipartFields = [
                KeyValueItem(key: "model", value: "voxtral-mini-latest")
            ]
            settings.responseMode = .jsonKeyPath
            settings.responseJSONKeyPath = "text"
            settings.secretHeaderName = "Authorization"
            settings.secretHeaderPrefix = "Bearer"
        case .elevenLabs:
            settings.endpointURL = "https://api.elevenlabs.io/v1/speech-to-text"
            settings.audioFieldName = "file"
            settings.extraMultipartFields = [
                KeyValueItem(key: "model_id", value: "scribe_v1")
            ]
            settings.responseMode = .jsonKeyPath
            settings.responseJSONKeyPath = "text"
            settings.secretHeaderName = "xi-api-key"
            settings.secretHeaderPrefix = ""
        case .custom:
            if settings.endpointURL.isEmpty {
                settings.audioFieldName = "file"
                settings.responseMode = .jsonKeyPath
                settings.responseJSONKeyPath = "text"
            }
        }
    }
}
