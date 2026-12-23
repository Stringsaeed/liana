import AppKit

/// The menu bar icon and its menu.
@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let recentLinks: RecentLinks
    private let openLink: (URL) -> Void
    private let showSettings: () -> Void
    private var statusItem: NSStatusItem?

    init(recentLinks: RecentLinks, openLink: @escaping (URL) -> Void, showSettings: @escaping () -> Void) {
        self.recentLinks = recentLinks
        self.openLink = openLink
        self.showSettings = showSettings
    }

    func install() {
        let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = LogoMark.menuBarImage
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        self.statusItem = statusItem
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        menu.addItem(.sectionHeader(title: recentLinks.urls.isEmpty ? "No Recent Links" : "Recent Links"))
        for url in recentLinks.urls {
            let item = makeItem(Self.title(for: url), action: #selector(openRecentLink))
            item.representedObject = url
            item.toolTip = url.absoluteString
            menu.addItem(item)
        }

        menu.addItem(.separator())
        menu.addItem(makeItem("Settings…", action: #selector(openSettings), key: ","))
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit Liana", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        menu.addItem(quit)
    }

    private func makeItem(_ title: String, action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    private static func title(for url: URL) -> String {
        let text = LinkText(url)
        let title = text.host + text.detail
        return title.count > 48 ? title.prefix(47) + "…" : title
    }

    @objc private func openRecentLink(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? URL else { return }
        openLink(url)
    }

    @objc private func openSettings() { showSettings() }
}
