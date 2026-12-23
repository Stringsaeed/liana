import Foundation

/// How the user arranged one browser or profile in the picker.
public struct EntryPreference: Codable, Hashable, Sendable {
    public var destination: Destination
    public var isHidden: Bool
    /// A single lowercase letter.
    public var shortcut: String?

    public init(destination: Destination, isHidden: Bool = false, shortcut: String? = nil) {
        self.destination = destination
        self.isHidden = isHidden
        self.shortcut = shortcut
    }
}

/// One choice in the picker: a browser, or one profile of a browser that has several.
public struct PickerEntry: Hashable, Identifiable, Sendable {
    public var browser: Browser
    public var profile: BrowserProfile?
    public var isHidden: Bool
    public var shortcut: String?

    public init(browser: Browser, profile: BrowserProfile? = nil, isHidden: Bool = false, shortcut: String? = nil) {
        self.browser = browser
        self.profile = profile
        self.isHidden = isHidden
        self.shortcut = shortcut
    }

    public var id: Destination { destination }
    public var destination: Destination {
        Destination(browserID: browser.id, profileID: profile?.id)
    }
}

extension PickerEntry {
    /// Applies the user's order, then appends anything they haven't arranged yet.
    public static func entries(browsers: [Browser], preferences: [EntryPreference]) -> [PickerEntry] {
        let choices = browsers.flatMap { browser -> [PickerEntry] in
            let profiles = browser.selectableProfiles
            // Without the full list, the plain browser is the only way to reach the other profiles.
            let needsPlainEntry = profiles.isEmpty || !browser.isProfileListComplete
            return ((needsPlainEntry ? [nil] : []) + profiles).map { profile in
                PickerEntry(browser: browser, profile: profile, isHidden: !browser.isShownByDefault)
            }
        }

        var remaining = choices
        var arranged: [PickerEntry] = []
        for preference in preferences {
            guard let index = remaining.firstIndex(where: { $0.destination == preference.destination }) else {
                continue
            }
            var entry = remaining.remove(at: index)
            entry.isHidden = preference.isHidden
            entry.shortcut = preference.shortcut
            arranged.append(entry)
        }
        return arranged + remaining
    }

    public var preference: EntryPreference {
        EntryPreference(destination: destination, isHidden: isHidden, shortcut: shortcut)
    }
}
