import SwiftUI

/// A titled card of related settings.
struct SettingsGroup<Content: View>: View {
    let title: String
    var caption: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                if let caption { Caption(caption) }
            }
            .padding(.horizontal, 4)
            VStack(alignment: .leading, spacing: 0) { content }
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()
        }
    }
}

/// One setting: what it is on the left, its control on the right.
struct SettingsRow<Control: View>: View {
    let title: String
    var caption: String?
    var minHeight: CGFloat = 52
    @ViewBuilder let control: Control

    var body: some View {
        HStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 13, weight: .medium))
                if let caption { Caption(caption) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 6) { control }
        }
        .padding(.vertical, 8)
        .frame(minHeight: minHeight)
    }
}

struct Caption: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundStyle(Color.inkMuted)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A text field that looks sunk into the page.
struct WellField: View {
    let title: String
    let prompt: String
    @Binding var text: String
    var font: Font = .system(size: 12.5)
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(title, text: $text, prompt: Text(prompt).foregroundStyle(Color.inkFaint))
            .labelsHidden()
            .textFieldStyle(.plain)
            .autocorrectionDisabled()
            .accessibilityLabel(title)
            .focused($isFocused)
            .font(font)
            .padding(.horizontal, 10)
            .frame(height: 28)
            .well()
            .overlay {
                // A text field doesn't pass its focus on to the views around it.
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.iris.opacity(isFocused ? 0.8 : 0), lineWidth: 1.5)
            }
    }
}

/// The scrolling content and fixed buttons of a sheet.
struct SheetLayout<Content: View, Buttons: View>: View {
    let title: String
    @ViewBuilder let content: Content
    @ViewBuilder let buttons: Buttons

    var body: some View {
        VStack(spacing: 0) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
                .frame(height: 44)
            Hairline()
            ScrollView {
                VStack(alignment: .leading, spacing: 24) { content }.padding(20)
            }
            .scrollBounceBehavior(.basedOnSize)
            Hairline()
            HStack(spacing: 8) { buttons }
                .padding(.horizontal, 16)
                .frame(height: 52)
        }
        .foregroundStyle(Color.ink)
        .background(Color.page)
    }
}
