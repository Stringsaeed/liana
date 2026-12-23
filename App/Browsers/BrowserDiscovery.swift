import AppKit
import LianaKit
import UniformTypeIdentifiers

/// Finds installed browsers.
enum BrowserDiscovery {
    /// A browser opens http, https and HTML. Requiring all three leaves out most download managers
    /// and chat apps that register for web links.
    static func installedBrowsers() -> [Browser] {
        let workspace = NSWorkspace.shared
        let candidates = workspace.urlsForApplications(toOpen: URL(string: "https://example.com")!)
        let otherHandlers = [
            workspace.urlsForApplications(toOpen: URL(string: "http://example.com")!),
            workspace.urlsForApplications(toOpen: .html),
        ].map { Set($0.compactMap(bundleID)) }

        var seen: Set<String> = [Bundle.main.bundleIdentifier ?? ""]
        return candidates
            .compactMap { url -> Browser? in
                guard let id = bundleID(of: url),
                      otherHandlers.allSatisfy({ $0.contains(id) }),
                      seen.insert(id).inserted
                else { return nil }
                let preferredURL = workspace.urlForApplication(withBundleIdentifier: id) ?? url
                return Browser(id: id, name: AppName.name(at: preferredURL), appURL: preferredURL)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private static func bundleID(of url: URL) -> String? {
        Bundle(url: url)?.bundleIdentifier
    }
}
