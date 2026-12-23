import AppKit
import LianaKit

@MainActor
enum BrowserLauncher {
    static func open(_ url: URL, in browser: Browser, profileID: String?, background: Bool) async throws {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = !background
        configuration.addsToRecentItems = false

        guard let profileID, let family = BrowserFamily(browserID: browser.id) else {
            _ = try await NSWorkspace.shared.open([url], withApplicationAt: browser.appURL, configuration: configuration)
            return
        }

        // macOS silently drops arguments for an app that is already running. A second instance does
        // receive them: it passes the link to the running browser and quits.
        let runningBrowser = runningInstance(of: browser)
        configuration.createsNewApplicationInstance = true
        configuration.arguments = family.launchArguments(profileID: profileID, url: url)
        // The second instance must stay in the background. If it came forward, macOS would return to
        // the previous app when it quits, leaving the browser behind.
        configuration.activates = !background && runningBrowser == nil
        _ = try await NSWorkspace.shared.openApplication(at: browser.appURL, configuration: configuration)

        if !background, let runningBrowser {
            NSApp.yieldActivation(to: runningBrowser)
            runningBrowser.activate()
        }
    }

    /// The oldest instance: a newer one may be a second instance that is about to quit.
    private static func runningInstance(of browser: Browser) -> NSRunningApplication? {
        NSRunningApplication.runningApplications(withBundleIdentifier: browser.id)
            .filter { $0.activationPolicy == .regular && !$0.isTerminated }
            .min { ($0.launchDate ?? .distantPast) < ($1.launchDate ?? .distantPast) }
    }
}
