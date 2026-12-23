import Observation
import LianaKit

/// The user's settings. Every change is saved and applies to the next link.
@MainActor
@Observable
final class SettingsModel {
    var configuration: Configuration {
        didSet {
            guard configuration != oldValue else { return }
            engine = Self.makeEngine(configuration)
            save()
            onChange?(configuration)
        }
    }

    @ObservationIgnored var onChange: ((Configuration) -> Void)?

    /// Set while changes can't be written to disk.
    private(set) var saveError: String?

    /// Compiled ahead of time so routing a link does no setup work.
    @ObservationIgnored private(set) var engine: RoutingEngine
    @ObservationIgnored private let store: ConfigurationStore

    init(store: ConfigurationStore) {
        self.store = store
        let configuration = store.load()
        self.configuration = configuration
        engine = Self.makeEngine(configuration)
    }

    private func save() {
        do {
            try store.save(configuration)
            saveError = nil
        } catch {
            Log.settings.error("Couldn't save settings: \(error.localizedDescription)")
            saveError = error.localizedDescription
        }
    }

    private static func makeEngine(_ configuration: Configuration) -> RoutingEngine {
        RoutingEngine(rules: configuration.rules, fallback: configuration.fallback)
    }
}
