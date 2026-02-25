import Foundation
import Combine

final class PreferencesStore: ObservableObject {
    private enum Keys {
        static let settings = "app.settings.v1"
    }

    @Published var settings: AppSettings {
        didSet { save() }
    }

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults

        if let data = userDefaults.data(forKey: Keys.settings),
           let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) {
            settings = decoded
        } else {
            settings = .defaults
        }
    }

    func applyPreset(_ preset: ProviderPreset) {
        var copy = settings
        ProviderPresetDefaults.apply(preset, to: &copy)
        settings = copy
    }

    private let userDefaults: UserDefaults

    private func save() {
        guard let data = try? JSONEncoder().encode(settings) else { return }
        userDefaults.set(data, forKey: Keys.settings)
    }
}
