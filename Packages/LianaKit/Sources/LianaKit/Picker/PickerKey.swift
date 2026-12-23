/// Maps physical keys to picker shortcuts.
///
/// Digits come from the key's position, so they work on layouts such as AZERTY or Arabic where the
/// number row types something else. Letters follow the layout when it types Latin letters and fall
/// back to the US position when it doesn't.
public enum PickerKey: Hashable, Sendable {
    /// Zero-based position in the list.
    case position(Int)
    case letter(String)

    public init?(keyCode: UInt16, characters: String?) {
        if let position = Self.digitPositions[keyCode] {
            self = .position(position)
        } else if let typed = characters?.lowercased(), Self.isLetter(typed) {
            self = .letter(typed)
        } else if let letter = Self.usLetters[keyCode] {
            self = .letter(letter)
        } else {
            return nil
        }
    }

    public static func isLetter(_ string: String) -> Bool {
        string.count == 1 && string.allSatisfy { ("a"..."z").contains($0) }
    }

    private static let digitPositions: [UInt16: Int] = [
        18: 0, 19: 1, 20: 2, 21: 3, 23: 4, 22: 5, 26: 6, 28: 7, 25: 8, // Number row
        83: 0, 84: 1, 85: 2, 86: 3, 87: 4, 88: 5, 89: 6, 91: 7, 92: 8, // Keypad
    ]

    private static let usLetters: [UInt16: String] = [
        0: "a", 1: "s", 2: "d", 3: "f", 4: "h", 5: "g", 6: "z", 7: "x", 8: "c", 9: "v", 11: "b",
        12: "q", 13: "w", 14: "e", 15: "r", 16: "y", 17: "t", 31: "o", 32: "u", 34: "i", 35: "p",
        37: "l", 38: "j", 40: "k", 45: "n", 46: "m",
    ]
}
