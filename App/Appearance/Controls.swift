import SwiftUI

/// A key as it looks on the keyboard. Lit while the key is held, or when it's the main action.
struct KeyCap: View {
    let key: String
    let isLit: Bool

    init(_ key: String, isLit: Bool = false) {
        self.key = key
        self.isLit = isLit
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 5, style: .continuous)
        Text(key)
            .font(.system(size: 10.5, weight: .medium).monospacedDigit())
            .foregroundStyle(isLit ? Color.onIris : .inkMuted)
            .padding(.horizontal, 5)
            .frame(minWidth: 18, minHeight: 18)
            .background {
                shape.fill(isLit ? Color.iris : .ink.opacity(0.07))
                    .shadow(color: .black.opacity(0.25), radius: 0, y: 0.5)
            }
    }
}

/// A shortcut, one cap for each key.
struct KeyCaps: View {
    let keys: [String]

    init(_ keys: String...) { self.keys = keys }

    var body: some View {
        HStack(spacing: 2) {
            ForEach(keys, id: \.self) { KeyCap($0) }
        }
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// Fits the system's keyboard focus ring to the control.
    func focusShape(cornerRadius: CGFloat = 8) -> some View {
        contentShape(.focusEffect, .rect(cornerRadius: cornerRadius, style: .continuous))
    }
}

struct RaisedButtonStyle: ButtonStyle {
    enum Role { case normal, primary, destructive }

    var role = Role.normal
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: ButtonStyleConfiguration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(role == .primary ? Color.onIris : role == .destructive ? .danger : .ink)
            .padding(.horizontal, 11)
            .frame(minHeight: 28)
            .raised(fill: role == .primary ? .primaryFill : .surfaceRaised, isPressed: configuration.isPressed)
            .contentShape(.rect)
            .focusShape()
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(isEnabled ? 1 : 0.45)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == RaisedButtonStyle {
    static var raised: RaisedButtonStyle { RaisedButtonStyle() }
    static func raised(_ role: RaisedButtonStyle.Role) -> RaisedButtonStyle { RaisedButtonStyle(role: role) }
}

/// An icon that only shows its button shape under the pointer.
struct GhostButtonStyle: ButtonStyle {
    @State private var isHovering = false

    func makeBody(configuration: ButtonStyleConfiguration) -> some View {
        configuration.label
            .labelStyle(.iconOnly)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(isHovering ? Color.ink : .inkMuted)
            .frame(width: 26, height: 26)
            .background(.primary.opacity(configuration.isPressed ? 0.12 : isHovering ? 0.07 : 0), in: .rect(cornerRadius: 7, style: .continuous))
            .contentShape(.rect)
            .focusShape(cornerRadius: 7)
            .onHover { isHovering = $0 }
    }
}

extension ButtonStyle where Self == GhostButtonStyle {
    static var ghost: GhostButtonStyle { GhostButtonStyle() }
}

/// An on/off switch. The title is only read aloud; the row around it shows its own.
struct Switch: View {
    let title: String
    @Binding var isOn: Bool

    init(_ title: String, isOn: Binding<Bool>) {
        self.title = title
        _isOn = isOn
    }

    var body: some View {
        Button {
            withAnimation(Motion.slide) { isOn.toggle() }
        } label: {
            Capsule()
                .fill((isOn ? Color.iris : .ink.opacity(0.15)).shadow(.inner(color: .black.opacity(0.18), radius: 1, y: 1)))
                .frame(width: 32, height: 19)
                .overlay(alignment: isOn ? .trailing : .leading) {
                    Circle().fill(.white).shadow(color: .black.opacity(0.3), radius: 1.5, y: 1).padding(1.5)
                }
                .contentShape(.capsule)
                .focusShape(cornerRadius: 9.5)
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation { Toggle(title, isOn: $isOn) }
    }
}

/// A few choices side by side.
struct Segmented<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let options: [(value: Value, label: String)]
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                let isSelected = option.value == selection
                Button {
                    withAnimation(Motion.slide) { selection = option.value }
                } label: {
                    Text(option.label)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(isSelected ? Color.ink : .inkMuted)
                        .padding(.horizontal, 10)
                        .frame(height: 24)
                        .background {
                            if isSelected {
                                Color.clear.raised(cornerRadius: 6).matchedGeometryEffect(id: "selection", in: namespace)
                            }
                        }
                        .contentShape(.rect)
                        .focusShape(cornerRadius: 6)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .well()
        .fixedSize()
        .accessibilityRepresentation {
            Picker(title, selection: $selection) {
                ForEach(options, id: \.value) { Text($0.label).tag($0.value) }
            }
        }
    }
}

/// A button that opens a menu, showing the current choice.
struct MenuButton<Label: View, Content: View>: View {
    @ViewBuilder let content: Content
    @ViewBuilder let label: Label

    var body: some View {
        Menu {
            content
        } label: {
            HStack(spacing: 6) {
                label
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(Color.inkFaint)
                    .accessibilityHidden(true)
            }
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(.raised)
        .fixedSize()
        .focusShape()
    }
}
