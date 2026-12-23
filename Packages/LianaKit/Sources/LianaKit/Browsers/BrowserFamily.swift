import Foundation

/// Browsers whose profiles can be listed and opened from outside.
///
/// Safari and Arc are absent on purpose: neither offers a supported way to open a link in a
/// given profile or space.
public enum BrowserFamily: Hashable, Sendable {
    /// Directory relative to `~/Library/Application Support`.
    case chromium(dataDirectory: String)
    case firefox(dataDirectory: String)

    public init?(browserID: String) {
        guard let family = Self.known[browserID.lowercased()] else { return nil }
        self = family
    }

    /// The file that lists the browser's profiles.
    public var profileListPath: String {
        switch self {
        case .chromium(let directory): directory + "/Local State"
        case .firefox(let directory): directory + "/profiles.ini"
        }
    }

    public func parseProfiles(_ data: Data) throws -> [BrowserProfile] {
        switch self {
        case .chromium: try ChromiumProfiles.parse(data)
        case .firefox: FirefoxProfiles.parse(data)
        }
    }

    public func launchArguments(profileID: String, url: URL) -> [String] {
        switch self {
        case .chromium: ["--profile-directory=\(profileID)", url.absoluteString]
        case .firefox: ["-P", profileID, "-new-tab", url.absoluteString]
        }
    }

    private static let known: [String: BrowserFamily] = [
        "com.google.chrome": .chromium(dataDirectory: "Google/Chrome"),
        "com.google.chrome.beta": .chromium(dataDirectory: "Google/Chrome Beta"),
        "com.google.chrome.dev": .chromium(dataDirectory: "Google/Chrome Dev"),
        "com.google.chrome.canary": .chromium(dataDirectory: "Google/Chrome Canary"),
        "com.google.chrome.for.testing": .chromium(dataDirectory: "Google/Chrome for Testing"),
        "org.chromium.chromium": .chromium(dataDirectory: "Chromium"),
        "com.brave.browser": .chromium(dataDirectory: "BraveSoftware/Brave-Browser"),
        "com.brave.browser.beta": .chromium(dataDirectory: "BraveSoftware/Brave-Browser-Beta"),
        "com.brave.browser.nightly": .chromium(dataDirectory: "BraveSoftware/Brave-Browser-Nightly"),
        "com.microsoft.edgemac": .chromium(dataDirectory: "Microsoft Edge"),
        "com.microsoft.edgemac.beta": .chromium(dataDirectory: "Microsoft Edge Beta"),
        "com.microsoft.edgemac.dev": .chromium(dataDirectory: "Microsoft Edge Dev"),
        "com.microsoft.edgemac.canary": .chromium(dataDirectory: "Microsoft Edge Canary"),
        "com.vivaldi.vivaldi": .chromium(dataDirectory: "Vivaldi"),
        "net.imput.helium": .chromium(dataDirectory: "net.imput.helium"),
        "org.mozilla.firefox": .firefox(dataDirectory: "Firefox"),
        "org.mozilla.firefoxdeveloperedition": .firefox(dataDirectory: "Firefox"),
        "org.mozilla.nightly": .firefox(dataDirectory: "Firefox"),
        "app.zen-browser.zen": .firefox(dataDirectory: "zen"),
        "io.gitlab.librewolf-community.librewolf": .firefox(dataDirectory: "librewolf"),
    ]
}
