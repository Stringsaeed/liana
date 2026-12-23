import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private lazy var environment = AppEnvironment()

    /// Links that launched the app are delivered right after this returns, so the receiver has to be
    /// in place already. Registering any later would drop them.
    func applicationWillFinishLaunching(_ notification: Notification) {
        environment.linkReceiver.start()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.make(settingsTarget: self, settingsAction: #selector(showSettings))
        environment.start()
        if LaunchReason(notification) == .openedByUser { showSettings() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showSettings()
        return false
    }

    /// HTML files. Web links arrive through `LinkReceiver`.
    func application(_ application: NSApplication, open urls: [URL]) {
        environment.linkReceiver.receive(urls)
    }

    /// Pages handed off from another device.
    func application(
        _ application: NSApplication,
        continue userActivity: NSUserActivity,
        restorationHandler: @escaping ([any NSUserActivityRestoring]) -> Void
    ) -> Bool {
        guard let url = userActivity.webpageURL else { return false }
        environment.linkReceiver.receiveHandoff(url)
        return true
    }

    @objc private func showSettings() {
        environment.settingsWindow.show()
    }
}
