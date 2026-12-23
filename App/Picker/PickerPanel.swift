import AppKit

/// A floating panel that takes the keyboard without activating the app, on any Space and above
/// full-screen apps.
final class PickerPanel: NSPanel {
    var onKeyDown: ((NSEvent) -> Bool)?
    var onModifiersChanged: ((NSEvent.ModifierFlags) -> Void)?

    init(contentView: NSView) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: PickerMetrics.width, height: 200),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        // `canJoinAllApplications` covers full-screen apps and Stage Manager sets of other apps.
        collectionBehavior = [.canJoinAllSpaces, .canJoinAllApplications, .fullScreenAuxiliary, .ignoresCycle]
        isFloatingPanel = true
        level = .popUpMenu // After `isFloatingPanel`, which resets the level.
        hidesOnDeactivate = false
        canHide = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        self.contentView = contentView
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func keyDown(with event: NSEvent) {
        if onKeyDown?(event) != true { super.keyDown(with: event) }
    }

    /// ⌘ combinations go to the menu bar unless they are claimed here first.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        onKeyDown?(event) == true || super.performKeyEquivalent(with: event)
    }

    override func flagsChanged(with event: NSEvent) {
        onModifiersChanged?(event.modifierFlags)
    }
}
