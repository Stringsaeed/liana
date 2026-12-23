import CoreGraphics
import Testing
@testable import LianaKit

@Suite struct PickerTests {
    private let screen = CGRect(x: -1920, y: 200, width: 1920, height: 1080)
    private let size = CGSize(width: 300, height: 400)

    private func frame(_ position: PickerPosition, pointer: CGPoint, size: CGSize? = nil) -> CGRect {
        PickerPlacement.frame(
            size: size ?? self.size, position: position, pointer: pointer,
            anchor: CGPoint(x: 40, y: 30), visibleFrame: screen
        )
    }

    @Test func pointerLandsOnTheAnchor() {
        let frame = frame(.pointer, pointer: CGPoint(x: -1000, y: 800))
        #expect(frame.minX == -1040)
        #expect(frame.maxY == 830)
    }

    @Test(arguments: [
        CGPoint(x: -1920, y: 200), CGPoint(x: 0, y: 1280), CGPoint(x: -1920, y: 1280), CGPoint(x: 0, y: 200),
        CGPoint(x: 9999, y: -9999),
    ])
    func staysOnScreenAtEveryCorner(pointer: CGPoint) {
        #expect(screen.contains(frame(.pointer, pointer: pointer)))
        #expect(screen.contains(frame(.center, pointer: pointer)))
    }

    @Test func shrinksToFitATinyScreen() {
        #expect(screen.contains(frame(.pointer, pointer: .zero, size: CGSize(width: 300, height: 5000))))
    }

    @Test func digitsIgnoreTheKeyboardLayout() {
        #expect(PickerKey(keyCode: 18, characters: "1") == .position(0))
        #expect(PickerKey(keyCode: 18, characters: "&") == .position(0))
        #expect(PickerKey(keyCode: 19, characters: "٢") == .position(1))
        #expect(PickerKey(keyCode: 92, characters: "9") == .position(8))
    }

    @Test func lettersFollowLatinLayoutsAndFallBackToPosition() {
        #expect(PickerKey(keyCode: 12, characters: "a") == .letter("a"))
        #expect(PickerKey(keyCode: 1, characters: "س") == .letter("s"))
        #expect(PickerKey(keyCode: 1, characters: "S") == .letter("s"))
        #expect(PickerKey(keyCode: 49, characters: " ") == nil)
    }
}
