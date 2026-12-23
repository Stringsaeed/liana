import AppKit
import LianaKit

/// Creates the app's objects and connects them.
@MainActor
final class AppEnvironment {
    let linkReceiver: LinkReceiver
    let settingsWindow: SettingsWindowController

    private let catalog: BrowserCatalog
    private let picker: PickerController
    private let statusItem: StatusItemController

    init() {
        let directory = Self.dataDirectory
        let settings = SettingsModel(store: ConfigurationStore(directory: directory))
        let catalog = BrowserCatalog(
            cache: ProfileCache(directory: directory),
            manualProfiles: settings.configuration.manualProfiles
        )
        settings.onChange = { catalog.manualProfiles = $0.manualProfiles }
        let activeApp = ActiveAppTracker()
        let recentLinks = RecentLinks()

        let settingsWindow = SettingsWindowController(settings: settings, catalog: catalog)
        let picker = PickerController(settings: settings, catalog: catalog)
        let router = LinkRouter(
            settings: settings,
            catalog: catalog,
            picker: picker,
            recentLinks: recentLinks,
            focus: FocusRestorer(activeApp: activeApp)
        )

        self.catalog = catalog
        self.picker = picker
        self.settingsWindow = settingsWindow
        linkReceiver = LinkReceiver(sourceResolver: SourceAppResolver(activeApp: activeApp)) { links, askFirst in
            router.route(links, askFirst: askFirst)
        }
        statusItem = StatusItemController(
            recentLinks: recentLinks,
            openLink: { router.route([IncomingLink(url: $0)], askFirst: true) },
            showSettings: { settingsWindow.show() }
        )
    }

    func start() {
        statusItem.install()
        catalog.refresh()
        picker.prepare()
    }

    /// `LIANA_DATA_DIR` lets a development build run without touching the real settings.
    private static var dataDirectory: URL {
        if let override = ProcessInfo.processInfo.environment["LIANA_DATA_DIR"], !override.isEmpty {
            return URL(filePath: override, directoryHint: .isDirectory)
        }
        return .applicationSupportDirectory.appending(path: "Liana", directoryHint: .isDirectory)
    }
}
