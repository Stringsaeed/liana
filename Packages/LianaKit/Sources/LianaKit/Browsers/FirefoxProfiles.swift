import Foundation

/// Reads the `[Profile…]` sections of Firefox's `profiles.ini`.
enum FirefoxProfiles {
    static func parse(_ data: Data) -> [BrowserProfile] {
        var profiles: [BrowserProfile] = []
        var isInProfileSection = false

        for line in String(decoding: data, as: UTF8.self).split(whereSeparator: \.isNewline) {
            let line = line.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("[") {
                isInProfileSection = line.hasPrefix("[Profile")
            } else if isInProfileSection, line.hasPrefix("Name=") {
                let name = String(line.dropFirst("Name=".count))
                profiles.append(BrowserProfile(id: name, name: name))
            }
        }
        return profiles
    }
}
