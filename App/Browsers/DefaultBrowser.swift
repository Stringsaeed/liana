import AppKit
import Observation

/// Whether Liana receives the links people click.
@MainActor
@Observable
final class DefaultBrowser {
    private(set) var isCurrent = DefaultBrowser.check()

    func refresh() {
        isCurrent = Self.check()
    }

    /// macOS asks the user to confirm.
    func makeCurrent() async {
        do {
            try await NSWorkspace.shared.setDefaultApplication(
                at: Bundle.main.bundleURL, toOpenURLsWithScheme: "http"
            )
        } catch {
            Log.settings.info("Default browser unchanged: \(error.localizedDescription)")
        }
        refresh()
    }

    private static func check() -> Bool {
        let handler = NSWorkspace.shared.urlForApplication(toOpen: URL(string: "https://example.com")!)
        return handler.flatMap(Bundle.init(url:))?.bundleIdentifier == Bundle.main.bundleIdentifier
    }
}
