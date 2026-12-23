import Foundation

public struct BrowserProfile: Codable, Hashable, Identifiable, Sendable {
    /// The identifier the browser expects on its command line.
    public var id: String
    public var name: String
    /// `0xRRGGBB`, when the browser assigns the profile a color.
    public var color: UInt32?

    public init(id: String, name: String, color: UInt32? = nil) {
        self.id = id
        self.name = name
        self.color = color
    }
}

public struct Browser: Hashable, Identifiable, Sendable {
    /// Bundle identifier.
    public var id: String
    public var name: String
    public var appURL: URL
    public var profiles: [BrowserProfile]
    /// `false` when the browser's own list couldn't be read, so `profiles` holds only what the user added.
    public var isProfileListComplete: Bool

    public init(
        id: String, name: String, appURL: URL, profiles: [BrowserProfile] = [], isProfileListComplete: Bool = true
    ) {
        self.id = id
        self.name = name
        self.appURL = appURL
        self.profiles = profiles
        self.isProfileListComplete = isProfileListComplete
    }

    /// The profiles worth offering separately. A browser with a single profile is just a browser.
    public var selectableProfiles: [BrowserProfile] {
        isProfileListComplete && profiles.count < 2 ? [] : profiles
    }

    /// Whether the picker offers this browser until the user decides otherwise.
    public var isShownByDefault: Bool {
        isInApplicationsFolder && !Self.linkPickers.contains(id.lowercased())
    }

    /// Apps like this one. They register as browsers but only pass links on.
    private static let linkPickers: Set<String> = [
        "com.browserosaurus", "se.johnste.finicky", "com.sindresorhus.velja", "com.choosyosx.choosy",
        "app.loshadki.openin",
    ]

    /// Developer tools keep private browser copies in caches; those shouldn't clutter the picker.
    private var isInApplicationsFolder: Bool {
        let path = appURL.path(percentEncoded: false)
        let userApplications = URL.homeDirectory.appending(path: "Applications/").path(percentEncoded: false)
        return ["/Applications/", "/System/", userApplications].contains { path.hasPrefix($0) }
    }
}

extension [Browser] {
    public enum Availability: Hashable, Sendable {
        case available(Browser)
        case missingBrowser
        case missingProfile(Browser)
    }

    /// Chromium creates a new profile when asked for one that doesn't exist, so check before launching.
    public func availability(of destination: Destination) -> Availability {
        guard let browser = first(where: { $0.id == destination.browserID }) else { return .missingBrowser }
        if let profileID = destination.profileID, !browser.profiles.contains(where: { $0.id == profileID }) {
            return .missingProfile(browser)
        }
        return .available(browser)
    }
}
