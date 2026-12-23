import SwiftUI

/// The logo next to “liana” in flat block letters.
struct Wordmark: View {
    var height: CGFloat = 24

    var body: some View {
        HStack(alignment: .bottom, spacing: height * 0.36) {
            LogoMarkView().frame(height: height)
            Letters().fill(Color.ink)
                .frame(width: height * 0.8 * Letters.size.width / Letters.size.height, height: height * 0.8)
        }
        .accessibilityElement()
        .accessibilityLabel("Liana")
    }
}

/// Letters are drawn on a grid: strokes are one square wide, small letters three squares tall.
private struct Letters: Shape {
    static let size = CGSize(width: 13.4, height: 5)

    func path(in rect: CGRect) -> Path {
        Self.outline.applying(CGAffineTransform(scaleX: rect.width / Self.size.width, y: rect.height / Self.size.height))
    }

    private static let outline: Path = {
        let glyphs: [(path: Path, width: CGFloat)] = [(l, 1), (i, 1), (a, 3), (n, 3), (a, 3)]
        let gap: CGFloat = 0.6
        var outline = Path()
        var x: CGFloat = 0
        for glyph in glyphs {
            outline.addPath(glyph.path, transform: CGAffineTransform(translationX: x, y: 0))
            x += glyph.width + gap
        }
        return outline
    }()

    private static let l = Path(CGRect(x: 0, y: 0, width: 1, height: 5))

    private static let i = Path(CGRect(x: 0, y: 0, width: 1, height: 1))
        .union(Path(CGRect(x: 0, y: 2, width: 1, height: 3)))

    private static let n = Path(CGRect(x: 0, y: 2, width: 3, height: 3))
        .subtracting(Path(CGRect(x: 1, y: 3, width: 1, height: 2)))

    // Too many strokes for three squares, so this is a block with two cuts.
    private static let a = Path(CGRect(x: 0, y: 2, width: 3, height: 3))
        .subtracting(Path(CGRect(x: 0, y: 2.8, width: 2, height: 0.35)))
        .subtracting(Path(CGRect(x: 1, y: 3.85, width: 1, height: 0.35)))
}
