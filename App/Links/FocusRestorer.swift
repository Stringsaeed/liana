import AppKit

/// Returns the keyboard to the app a link came from.
@MainActor
final class FocusRestorer {
    private struct Hold {
        let app: NSRunningApplication
        let browserID: String
        let deadline: ContinuousClock.Instant
    }

    private let activeApp: ActiveAppTracker
    private var hold: Hold?

    init(activeApp: ActiveAppTracker) {
        self.activeApp = activeApp
        activeApp.onActivate = { [weak self] in self?.applicationDidActivate($0) }
    }

    func restore() {
        guard NSApp.isActive, let app = activeApp.lastActiveApp else { return }
        NSApp.yieldActivation(to: app)
        app.activate()
    }

    /// Chromium browsers come forward when a second instance passes them a link, even in the
    /// background. This sends the user straight back, once.
    func keepBehind(browserID: String) {
        guard let app = activeApp.lastActiveApp, app.bundleIdentifier != browserID else { return }
        hold = Hold(app: app, browserID: browserID, deadline: .now + .milliseconds(1500))
    }

    private func applicationDidActivate(_ app: NSRunningApplication) {
        guard let hold, app.bundleIdentifier == hold.browserID else { return }
        self.hold = nil
        if .now < hold.deadline { hold.app.activate() }
    }
}
