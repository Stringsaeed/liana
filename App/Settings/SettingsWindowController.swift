import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController {
    /// As tall as the window's own title bar once it has a toolbar, so its buttons line up with ours.
    static let titleBarHeight: CGFloat = 42

    private let settings: SettingsModel
    private let catalog: BrowserCatalog
    private let defaultBrowser = DefaultBrowser()
    private var window: NSWindow?

    init(settings: SettingsModel, catalog: BrowserCatalog) {
        self.settings = settings
        self.catalog = catalog
    }

    func show() {
        catalog.refresh()
        defaultBrowser.refresh()
        let window = window ?? makeWindow()
        self.window = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        // Activation can be refused when another app is in front; the window should appear regardless.
        window.orderFrontRegardless()
        // Nothing is being typed yet, so no control starts out with a focus ring.
        window.makeFirstResponder(nil)
    }

    private func makeWindow() -> NSWindow {
        let view = SettingsView()
            .environment(settings)
            .environment(catalog)
            .environment(defaultBrowser)
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.title = "Liana Settings"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
        window.toolbar = NSToolbar()
        window.toolbarStyle = .unifiedCompact
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.setContentSize(NSSize(width: 880, height: 640))
        window.center()
        window.setFrameAutosaveName("SettingsWindow")
        return window
    }
}
