// Draws the disk image's window from the app's own logo and colors. Run it with Scripts/make-artwork.sh.
import AppKit
import SwiftUI

/// The logo's vine, stretched out: it passes the poles on its way to Applications.
private struct DiskImageBackground: View {
    static let size = CGSize(width: 660, height: 440)
    /// Where `Scripts/release/make-dmg.sh` puts the two icons.
    static let app = CGPoint(x: 170, y: 232)
    static let applications = CGPoint(x: 490, y: 232)
    static let paper = Color(rgb: 0xFAFAF9)

    var body: some View {
        ZStack {
            Self.paper
            Canvas { context, _ in drawVine(in: context) }
            VStack(spacing: 14) {
                Wordmark(height: 42)
                Text("Every link knows where to go.")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.ink)
                Spacer()
                Text("Drag Liana onto Applications")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.inkMuted)
            }
            .padding(.vertical, 34)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .environment(\.colorScheme, .light)
    }

    private func drawVine(in context: GraphicsContext) {
        let y = Self.app.y
        var poles = Path()
        for x in [296.0, 330, 364] {
            poles.move(to: CGPoint(x: x, y: y - 58))
            poles.addLine(to: CGPoint(x: x, y: y + 58))
        }
        context.stroke(poles, with: .color(.vinePole), style: StrokeStyle(lineWidth: 9, lineCap: .round))

        let end = CGPoint(x: Self.applications.x - 72, y: y)
        var vine = Path()
        vine.move(to: CGPoint(x: Self.app.x + 72, y: y))
        vine.addCurve(
            to: CGPoint(x: 330, y: y), control1: CGPoint(x: 270, y: y + 44), control2: CGPoint(x: 300, y: y + 44)
        )
        vine.addCurve(
            to: end, control1: CGPoint(x: 360, y: y - 44), control2: CGPoint(x: 384, y: y)
        )
        var arrow = Path()
        arrow.move(to: CGPoint(x: end.x - 11, y: y - 11))
        arrow.addLine(to: end)
        arrow.addLine(to: CGPoint(x: end.x - 11, y: y + 11))
        let line = StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round)
        context.stroke(vine, with: .color(Self.paper), style: StrokeStyle(lineWidth: 14))
        context.stroke(vine, with: .color(.vine), style: line)
        context.stroke(arrow, with: .color(.vine), style: line)
    }
}

@main
private enum MakeBackground {
    @MainActor
    static func main() throws {
        NSApplication.shared.appearance = NSAppearance(named: .aqua)
        let renderer = ImageRenderer(content: DiskImageBackground())
        renderer.scale = 2
        guard let image = renderer.cgImage else { fatalError("Couldn't draw the background") }
        let bitmap = NSBitmapImageRep(cgImage: image)
        bitmap.size = DiskImageBackground.size // Finder reads this as a Retina image.
        try bitmap.representation(using: .png, properties: [:])!
            .write(to: URL(filePath: CommandLine.arguments[1]))
    }
}
