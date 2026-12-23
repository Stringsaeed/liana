import SwiftUI

/// Depth comes from thin lines and soft shadows: cards sit on the page, buttons sit on cards, and
/// fields sink into them.
extension View {
    /// Puts the view on a floating, slightly see-through panel.
    func floatingPanel(cornerRadius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return background { BehindWindowBlur(material: .popover).overlay(Color.surface.opacity(0.72)).clipShape(shape) }
            .overlay { shape.strokeBorder(Color.hairline) }
    }

    /// Makes a whole window see-through. The window itself has to be transparent.
    func translucentWindow() -> some View {
        background { BehindWindowBlur(material: .sidebar).overlay(Color.sidebar.opacity(0.6)).ignoresSafeArea() }
    }

    func card() -> some View {
        background { CardBackground() }
    }

    func raised(cornerRadius: CGFloat = 8, fill: Color = .surfaceRaised, isPressed: Bool = false) -> some View {
        background { RaisedBackground(cornerRadius: cornerRadius, fill: fill, isPressed: isPressed) }
    }

    func well(cornerRadius: CGFloat = 8) -> some View {
        background { WellBackground(cornerRadius: cornerRadius) }
    }

    /// Shows the rows of a list as one card with lines in between.
    ///
    /// A row can't draw outside itself, so the space around the card belongs to the rows. That
    /// leaves room for the same shadow every other card has.
    func cardRow(isFirst: Bool, isLast: Bool) -> some View {
        padding(.horizontal, CardBackground.listMargin + 16)
            .padding(.top, isFirst ? CardBackground.listMargin : 0)
            .padding(.bottom, isLast ? CardBackground.listMargin : 0)
            .listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
            .listRowBackground(CardSlice(isFirst: isFirst, isLast: isLast))
    }
}

extension List {
    /// For lists whose rows use `cardRow`.
    func cardList() -> some View {
        listStyle(.plain)
            .scrollContentBackground(.hidden)
            .alternatingRowBackgrounds(.disabled)
            .environment(\.defaultMinListRowHeight, 1)
    }
}

struct Hairline: View {
    var isVertical = false

    var body: some View {
        Color.hairline.frame(width: isVertical ? 1 : nil, height: isVertical ? nil : 1)
    }
}

private struct CardBackground: View {
    static let listMargin: CGFloat = 24

    var body: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Color.surface)
            .strokeBorder(Color.hairline)
            .shadow(color: .black.opacity(0.08), radius: 5, y: 2)
    }
}

/// The part of a card that lies behind one row of a list.
private struct CardSlice: View {
    let isFirst: Bool
    let isLast: Bool

    var body: some View {
        // Where the card goes on in the next row, it reaches far enough past this one to hide its
        // rounded end, and is cut off.
        CardBackground()
            .padding(.horizontal, CardBackground.listMargin)
            .padding(.top, isFirst ? CardBackground.listMargin : -40)
            .padding(.bottom, isLast ? CardBackground.listMargin : -40)
            .clipped()
            .overlay(alignment: .bottom) {
                if !isLast { Hairline().padding(.horizontal, CardBackground.listMargin + 16) }
            }
    }
}

private struct RaisedBackground: View {
    let cornerRadius: CGFloat
    let fill: Color
    let isPressed: Bool
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let isDark = colorScheme == .dark
        shape
            .fill(fill)
            .overlay {
                // Light falls from above.
                shape.fill(LinearGradient(
                    colors: [.white.opacity(isPressed ? 0 : 0.1), .white.opacity(0)],
                    startPoint: .top, endPoint: .center
                ))
            }
            .overlay { shape.strokeBorder(isDark ? .white.opacity(0.09) : .black.opacity(0.11)) }
            .shadow(color: .black.opacity(isPressed ? 0 : isDark ? 0.35 : 0.09), radius: 1.5, y: 1)
    }
}

private struct WellBackground: View {
    let cornerRadius: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        shape
            .fill(Color.ink.opacity(0.04).shadow(.inner(color: .black.opacity(0.14), radius: 1.5, y: 1)))
            .overlay { shape.strokeBorder(Color.hairline) }
    }
}

private struct BehindWindowBlur: NSViewRepresentable {
    let material: NSVisualEffectView.Material

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = .behindWindow
        // The app is usually inactive while the picker is open; it shouldn't look that way.
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}
