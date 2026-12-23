import AppKit

/// Remembers the app the user was in before a link brought Liana forward.
@MainActor
final class ActiveAppTracker {
    private(set) var lastActiveApp: NSRunningApplication?
    var onActivate: ((NSRunningApplication) -> Void)?

    init() {
        remember(NSWorkspace.shared.frontmostApplication)
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(applicationDidActivate),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )
    }

    @objc private func applicationDidActivate(_ notification: Notification) {
        guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else {
            return
        }
        remember(app)
        onActivate?(app)
    }

    private func remember(_ app: NSRunningApplication?) {
        guard let app, app != .current else { return }
        lastActiveApp = app
    }
}
