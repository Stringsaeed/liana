import AppKit

/// What choosing a browser does, depending on the modifier key being held.
enum PickerMode {
    case open
    case background
    case always

    init(_ modifiers: NSEvent.ModifierFlags) {
        if modifiers.contains(.command) {
            self = .always
        } else if modifiers.contains(.option) {
            self = .background
        } else {
            self = .open
        }
    }
}

/// Ignores modifiers that were already down when the picker appeared.
///
/// Terminals open links with ⌘-click. Without this, picking a browser before letting go of ⌘ would
/// create a rule nobody asked for.
struct ModifierLatch {
    private var ignored: NSEvent.ModifierFlags

    init(heldKeys: NSEvent.ModifierFlags) {
        ignored = heldKeys.intersection([.command, .option])
    }

    mutating func mode(for modifiers: NSEvent.ModifierFlags) -> PickerMode {
        ignored.formIntersection(modifiers)
        return PickerMode(modifiers.subtracting(ignored))
    }
}
