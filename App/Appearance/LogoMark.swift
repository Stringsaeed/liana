import SwiftUI

/// The logo: a vine that passes two poles and climbs the third. The app icon, menu bar icon and
/// wordmark are all drawn from this.
enum LogoMark {
    static let size = CGSize(width: 55, height: 60)
    static let lineWidth: CGFloat = 8

    static let poles = Path {
        $0.move(to: CGPoint(x: 15, y: 4))
        $0.addLine(to: CGPoint(x: 15, y: 42))
        $0.move(to: CGPoint(x: 33, y: 4))
        $0.addLine(to: CGPoint(x: 33, y: 35))
    }

    static let vine = Path {
        $0.move(to: CGPoint(x: 4, y: 56))
        $0.addCurve(
            to: CGPoint(x: 51, y: 24),
            control1: CGPoint(x: 23, y: 56),
            control2: CGPoint(x: 51, y: 48)
        )
        $0.addLine(to: CGPoint(x: 51, y: 4))
    }

    /// Black and clear only, so the menu bar can color it.
    @MainActor static let menuBarImage: NSImage = {
        let height: CGFloat = 15
        let scale = height / size.height
        let image = NSImage(size: NSSize(width: size.width * scale, height: height), flipped: true) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.scaleBy(x: scale, y: scale)
            context.setLineCap(.round)
            context.setLineWidth(lineWidth)
            context.setStrokeColor(.init(gray: 0, alpha: 0.45))
            context.addPath(poles.cgPath)
            context.strokePath()
            context.setStrokeColor(.black)
            context.addPath(vine.cgPath)
            context.strokePath()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Liana"
        return image
    }()
}

struct LogoMarkView: View {
    var poles = Color.vinePole
    var vine = Color.vine

    var body: some View {
        Canvas { context, size in
            let scale = size.width / LogoMark.size.width
            context.scaleBy(x: scale, y: scale)
            let style = StrokeStyle(lineWidth: LogoMark.lineWidth, lineCap: .round)
            context.stroke(LogoMark.poles, with: .color(poles), style: style)
            context.stroke(LogoMark.vine, with: .color(vine), style: style)
        }
        .aspectRatio(LogoMark.size, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
