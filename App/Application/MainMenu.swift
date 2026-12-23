import AppKit

/// Menu bar apps never show this menu, but it still supplies the standard shortcuts in Settings.
@MainActor
enum MainMenu {
    static func make(settingsTarget: AnyObject, settingsAction: Selector) -> NSMenu {
        let settings = NSMenuItem(title: "Settings…", action: settingsAction, keyEquivalent: ",")
        settings.target = settingsTarget

        let menu = NSMenu()
        menu.addItem(submenu("Liana", [
            settings,
            .separator(),
            NSMenuItem(title: "Quit Liana", action: #selector(NSApplication.terminate), keyEquivalent: "q"),
        ]))
        menu.addItem(submenu("Edit", [
            NSMenuItem(title: "Undo", action: Selector(("undo:")), keyEquivalent: "z"),
            NSMenuItem(title: "Redo", action: Selector(("redo:")), keyEquivalent: "Z"),
            .separator(),
            NSMenuItem(title: "Cut", action: #selector(NSText.cut), keyEquivalent: "x"),
            NSMenuItem(title: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c"),
            NSMenuItem(title: "Paste", action: #selector(NSText.paste), keyEquivalent: "v"),
            NSMenuItem(title: "Select All", action: #selector(NSText.selectAll), keyEquivalent: "a"),
        ]))
        menu.addItem(submenu("Window", [
            NSMenuItem(title: "Close", action: #selector(NSWindow.performClose), keyEquivalent: "w"),
            NSMenuItem(title: "Minimize", action: #selector(NSWindow.performMiniaturize), keyEquivalent: "m"),
        ]))
        return menu
    }

    private static func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
        let item = NSMenuItem()
        item.submenu = NSMenu(title: title)
        items.forEach { item.submenu?.addItem($0) }
        return item
    }
}
