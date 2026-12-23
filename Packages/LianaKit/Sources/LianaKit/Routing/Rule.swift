import Foundation

/// A browser, and optionally one of its profiles.
public struct Destination: Codable, Hashable, Sendable {
    public var browserID: String
    /// `nil` leaves the choice of profile to the browser.
    public var profileID: String?

    public init(browserID: String, profileID: String? = nil) {
        self.browserID = browserID
        self.profileID = profileID
    }
}

/// An application links can come from. The name is kept so rules stay readable after an uninstall.
public struct SourceApp: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}

public enum RouteAction: Codable, Hashable, Sendable {
    case ask
    case open(destination: Destination)

    public var destination: Destination? {
        if case .open(let destination) = self { destination } else { nil }
    }
}

/// Sends links somewhere when every condition that is set holds. Conditions left empty match anything.
public struct Rule: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var isEnabled: Bool
    /// The link matches at least one of these.
    public var patterns: [URLPattern]
    /// The link was opened from one of these.
    public var sourceApps: [SourceApp]
    public var schedule: Schedule?
    public var action: RouteAction

    public init(
        id: UUID = UUID(),
        isEnabled: Bool = true,
        patterns: [URLPattern] = [],
        sourceApps: [SourceApp] = [],
        schedule: Schedule? = nil,
        action: RouteAction = .ask
    ) {
        self.id = id
        self.isEnabled = isEnabled
        self.patterns = patterns
        self.sourceApps = sourceApps
        self.schedule = schedule
        self.action = action
    }

    public var matchesEverything: Bool {
        patterns.isEmpty && sourceApps.isEmpty && schedule == nil
    }
}
