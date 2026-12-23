import AppKit
import LianaKit

/// Sends each link to the browser its rule names, or to the picker.
///
/// A link is never dropped: whenever a browser can't be opened, the picker appears and says why.
@MainActor
final class LinkRouter {
    private let settings: SettingsModel
    private let catalog: BrowserCatalog
    private let picker: PickerController
    private let recentLinks: RecentLinks
    private let focus: FocusRestorer

    init(
        settings: SettingsModel,
        catalog: BrowserCatalog,
        picker: PickerController,
        recentLinks: RecentLinks,
        focus: FocusRestorer
    ) {
        self.settings = settings
        self.catalog = catalog
        self.picker = picker
        self.recentLinks = recentLinks
        self.focus = focus

        picker.onChoose = { [weak self] in self?.handle($0) }
        picker.onClose = { focus.restore() }
    }

    func route(_ links: [IncomingLink], askFirst: Bool) {
        for link in links {
            recentLinks.add(link.url)
            let request = LinkRequest(url: link.url, sourceAppID: link.source?.id)
            switch askFirst ? .ask : settings.engine.decide(request).action {
            case .ask: picker.present(link)
            case .open(let destination): open(link, in: destination, background: false)
            }
        }
    }

    private func handle(_ choice: PickerController.Choice) {
        if choice.mode == .always, let host = choice.link.url.routingHost {
            settings.configuration.remember(host: host, destination: choice.destination)
        }
        open(choice.link, in: choice.destination, background: choice.mode == .background)
    }

    private func open(_ link: IncomingLink, in destination: Destination, background: Bool) {
        switch catalog.browsers.availability(of: destination) {
        case .missingBrowser:
            picker.present(link, notice: "The browser for this link isn’t installed.")
        case .missingProfile(let browser):
            picker.present(link, notice: "The \(browser.name) profile for this link no longer exists.")
        case .available(let browser):
            if background { focus.keepBehind(browserID: browser.id) }
            Task {
                do {
                    try await BrowserLauncher.open(
                        link.url, in: browser, profileID: destination.profileID, background: background
                    )
                    Log.links.info("Handed over in \(link.receivedAt.duration(to: .now).milliseconds, format: .fixed(precision: 1)) ms")
                } catch {
                    Log.links.error("Couldn't open \(browser.id): \(error.localizedDescription)")
                    picker.present(link, notice: "\(browser.name) couldn’t be opened.")
                }
            }
        }
    }
}

extension Duration {
    var milliseconds: Double { self / .milliseconds(1) }
}
