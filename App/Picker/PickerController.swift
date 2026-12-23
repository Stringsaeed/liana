import AppKit
import SwiftUI
import LianaKit

/// Shows the picker and turns keys and clicks into a choice.
///
/// The panel is built once and reused, so showing it only updates its content.
@MainActor
final class PickerController: NSObject, NSWindowDelegate {
    struct Choice {
        let link: IncomingLink
        let destination: Destination
        let mode: PickerMode
    }

    private struct Request {
        let link: IncomingLink
        let notice: String?
    }

    var onChoose: ((Choice) -> Void)?
    var onClose: (() -> Void)?

    private let settings: SettingsModel
    private let catalog: BrowserCatalog
    private let sourceIcons = SourceAppIcons()
    private let model = PickerModel()
    private var queue: [Request] = []
    private var latch = ModifierLatch(heldKeys: [])
    private var pointerAtShow = CGPoint.zero
    private var shownAt = ContinuousClock.now
    private var outsideClickMonitor: Any?

    private lazy var panel = makePanel()

    init(settings: SettingsModel, catalog: BrowserCatalog) {
        self.settings = settings
        self.catalog = catalog
    }

    /// Builds the panel and renders it once off screen, so the first link doesn't pay for it.
    func prepare() {
        guard !panel.isVisible else { return }
        let sample = IncomingLink(url: URL(string: "https://example.com/path")!)
        model.show(sample, entries: visibleEntries(), notice: nil)
        panel.setContentSize(PickerMetrics.size(for: model))
        panel.contentView?.layoutSubtreeIfNeeded()
        panel.displayIfNeeded()
    }

    /// Links that arrive while the picker is open wait their turn.
    func present(_ link: IncomingLink, notice: String? = nil) {
        queue.append(Request(link: link, notice: notice))
        if panel.isVisible {
            model.waitingCount = queue.count - 1
        } else {
            showNext()
        }
    }

    // MARK: Showing

    private func showNext() {
        guard let request = queue.first else { return close() }

        model.show(request.link, entries: visibleEntries(), notice: request.notice)
        model.waitingCount = queue.count - 1
        latch = ModifierLatch(heldKeys: NSEvent.modifierFlags)
        model.mode = .open

        placePanel(keepingPosition: panel.isVisible)
        shownAt = .now
        panel.orderFrontRegardless()
        panel.makeKey()
        panel.displayIfNeeded()
        CATransaction.flush()
        panel.invalidateShadow()
        watchForOutsideClicks()

        let elapsed = request.link.receivedAt.duration(to: .now).milliseconds
        Log.picker.info("Shown in \(elapsed, format: .fixed(precision: 1), privacy: .public) ms")

        // The next link benefits from anything that changed; this one doesn't wait for it.
        catalog.refresh()
    }

    private func visibleEntries() -> [PickerEntry] {
        let entries = PickerEntry.entries(browsers: catalog.browsers, preferences: settings.configuration.entries)
        let visible = entries.filter { !$0.isHidden }
        return visible.isEmpty ? entries : visible
    }

    private func placePanel(keepingPosition: Bool) {
        let size = PickerMetrics.size(for: model)
        pointerAtShow = NSEvent.mouseLocation

        if keepingPosition {
            let top = panel.frame.maxY
            panel.setFrame(NSRect(x: panel.frame.minX, y: top - size.height, width: size.width, height: size.height), display: false)
            return
        }
        let screen = NSScreen.screens.first { NSMouseInRect(pointerAtShow, $0.frame, false) } ?? NSScreen.main
        guard let screen else { return }
        let frame = PickerPlacement.frame(
            size: size,
            position: settings.configuration.pickerPosition,
            pointer: pointerAtShow,
            anchor: PickerMetrics.pointerAnchor,
            visibleFrame: screen.visibleFrame
        )
        panel.setFrame(frame, display: false)
    }

    private func makePanel() -> PickerPanel {
        let view = PickerView(
            model: model,
            icon: { [catalog] in catalog.icon(for: $0) },
            sourceIcon: { [sourceIcons] in sourceIcons.icon(for: $0) },
            onHover: { [weak self] in self?.hover($0) },
            onChoose: { [weak self] in self?.choose($0) },
            onCopy: { [weak self] in self?.copyLink() }
        )
        let hostingView = NSHostingView(rootView: view)
        hostingView.sizingOptions = []
        let panel = PickerPanel(contentView: hostingView)
        panel.delegate = self
        panel.onKeyDown = { [weak self] in self?.handleKey($0) ?? false }
        panel.onModifiersChanged = { [weak self] in self?.updateMode($0) }
        return panel
    }

    // MARK: Choosing

    private func choose(_ index: Int) {
        guard let link = model.link, model.entries.indices.contains(index), !queue.isEmpty else { return }
        let mode = model.mode == .always && !model.canAlwaysOpen ? .open : model.mode
        let choice = Choice(link: link, destination: model.entries[index].destination, mode: mode)
        queue.removeFirst()

        if queue.isEmpty {
            hide()
            onChoose?(choice)
            if mode == .background { onClose?() }
        } else {
            onChoose?(choice)
            showNext()
        }
    }

    private func copyLink() {
        guard let url = model.link?.url else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(url.absoluteString, forType: .string)
        skip()
    }

    /// Drops the current link. It stays available under Recent Links in the menu bar.
    private func skip() {
        if !queue.isEmpty { queue.removeFirst() }
        showNext()
    }

    private func close() {
        queue.removeAll()
        guard panel.isVisible else { return }
        hide()
        onClose?()
    }

    private func hide() {
        outsideClickMonitor.map(NSEvent.removeMonitor)
        outsideClickMonitor = nil
        panel.orderOut(nil)
    }

    // MARK: Input

    private func updateMode(_ modifiers: NSEvent.ModifierFlags) {
        let mode = latch.mode(for: modifiers)
        model.mode = mode == .always && !model.canAlwaysOpen ? .open : mode
    }

    private func handleKey(_ event: NSEvent) -> Bool {
        updateMode(event.modifierFlags)

        switch Int(event.keyCode) {
        case KeyCode.escape: skip()
        case KeyCode.return, KeyCode.enter, KeyCode.space: choose(model.selection)
        case KeyCode.down: moveSelection(by: 1)
        case KeyCode.up: moveSelection(by: -1)
        case KeyCode.tab: moveSelection(by: event.modifierFlags.contains(.shift) ? -1 : 1)
        default:
            guard let key = PickerKey(keyCode: event.keyCode, characters: event.charactersIgnoringModifiers) else {
                return false
            }
            if key == .letter("c"), event.modifierFlags.contains(.command) {
                copyLink()
                return true
            }
            guard let index = model.index(for: key) else { return false }
            choose(index)
        }
        return true
    }

    /// The panel often opens under a resting pointer, which must not steal the keyboard's selection.
    private func hover(_ index: Int) {
        guard NSEvent.mouseLocation != pointerAtShow else { return }
        withAnimation(Motion.slide) { model.select(index) }
    }

    private func moveSelection(by offset: Int) {
        withAnimation(Motion.slide) { model.moveSelection(by: offset) }
    }

    private func watchForOutsideClicks() {
        guard outsideClickMonitor == nil else { return }
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }
    }

    /// Losing the keyboard closes the picker, except right after it opens: the app the link came from
    /// may still be settling and take the keyboard back once.
    func windowDidResignKey(_ notification: Notification) {
        guard panel.isVisible else { return }
        if shownAt.duration(to: .now) < .milliseconds(400) {
            Task { if panel.isVisible { panel.makeKey() } }
        } else {
            close()
        }
    }
}

private enum KeyCode {
    static let `return` = 36
    static let tab = 48
    static let space = 49
    static let escape = 53
    static let enter = 76
    static let down = 125
    static let up = 126
}
