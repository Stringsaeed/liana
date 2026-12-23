import Foundation

/// Everything the user can change, stored as one JSON file.
public struct Configuration: Codable, Hashable, Sendable {
    public static let currentVersion = 1

    public private(set) var version = Configuration.currentVersion
    public var rules: [Rule] = []
    /// Applies when no rule matches.
    public var fallback: RouteAction = .ask
    public var entries: [EntryPreference] = []
    public var pickerPosition: PickerPosition = .pointer
    /// Profiles the user described for browsers whose profile list can't be read, by browser ID.
    public var manualProfiles: [String: [BrowserProfile]] = [:]

    public init() {}

    /// Missing keys take their defaults, so older files keep loading as settings are added.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let version = try container.decodeIfPresent(Int.self, forKey: .version) ?? Self.currentVersion
        guard version <= Self.currentVersion else {
            throw DecodingError.dataCorruptedError(
                forKey: .version, in: container, debugDescription: "Written by a newer version of the app"
            )
        }
        rules = try container.decodeIfPresent([Rule].self, forKey: .rules) ?? rules
        fallback = try container.decodeIfPresent(RouteAction.self, forKey: .fallback) ?? fallback
        entries = try container.decodeIfPresent([EntryPreference].self, forKey: .entries) ?? entries
        pickerPosition = try container.decodeIfPresent(PickerPosition.self, forKey: .pickerPosition) ?? pickerPosition
        manualProfiles = try container.decodeIfPresent([String: [BrowserProfile]].self, forKey: .manualProfiles)
            ?? manualProfiles
    }

    /// Always opens `host` in `destination`, replacing an earlier choice for the same host.
    public mutating func remember(host: String, destination: Destination) {
        let pattern = URLPattern(host)
        rules.removeAll { rule in
            rule.patterns == [pattern] && rule.sourceApps.isEmpty && rule.schedule == nil
        }
        rules.insert(Rule(patterns: [pattern], action: .open(destination: destination)), at: 0)
    }

    /// Saves the picker's arrangement, keeping preferences for browsers that aren't installed right now.
    public mutating func arrange(_ arrangement: [PickerEntry]) {
        let destinations = Set(arrangement.map(\.destination))
        entries = arrangement.map(\.preference) + entries.filter { !destinations.contains($0.destination) }
    }
}
