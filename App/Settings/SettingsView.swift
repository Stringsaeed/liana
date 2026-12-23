import SwiftUI
import LianaKit

struct SettingsView: View {
    @Environment(SettingsModel.self) private var settings
    @State private var pane = SettingsPane.general

    var body: some View {
        VStack(spacing: 0) {
            Breadcrumbs(pane: pane)
            Hairline()
            HStack(spacing: 0) {
                Sidebar(selection: $pane).frame(width: 216)
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.page)
                    .clipShape(.rect(cornerRadius: 14, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.hairline) }
                    .padding(8)
            }
        }
        .foregroundStyle(Color.ink)
        .ignoresSafeArea()
        .frame(minWidth: 760, minHeight: 480)
        .translucentWindow()
    }

    private var content: some View {
        VStack(spacing: 0) {
            if let error = settings.saveError { SaveErrorBanner(error: error) }
            switch pane {
            case .general: GeneralPane()
            case .rules: RulesPane()
            case .browsers: BrowsersPane()
            }
        }
    }
}

enum SettingsPane: String, CaseIterable, Identifiable {
    case general = "General"
    case rules = "Rules"
    case browsers = "Browsers"

    var id: Self { self }

    var symbol: String {
        switch self {
        case .general: "gearshape"
        case .rules: "arrow.triangle.branch"
        case .browsers: "macwindow"
        }
    }

    var key: Character {
        switch self {
        case .general: "1"
        case .rules: "2"
        case .browsers: "3"
        }
    }
}

/// Fills the title bar, next to the window's own buttons.
private struct Breadcrumbs: View {
    let pane: SettingsPane

    var body: some View {
        HStack(spacing: 10) {
            Text("Settings").foregroundStyle(Color.inkMuted)
            Image(systemName: "chevron.right").font(.system(size: 9, weight: .semibold)).foregroundStyle(Color.inkFaint)
            Text(pane.rawValue).fontWeight(.medium)
        }
        .font(.system(size: 13))
        .padding(.leading, 92)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: SettingsWindowController.titleBarHeight)
        .accessibilityHidden(true)
    }
}

private struct Sidebar: View {
    @Binding var selection: SettingsPane
    @Environment(SettingsModel.self) private var settings
    @Environment(BrowserCatalog.self) private var catalog
    @Namespace private var namespace

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Wordmark()
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
            VStack(spacing: 1) {
                ForEach(SettingsPane.allCases) { pane in
                    Button {
                        withAnimation(Motion.slide) { selection = pane }
                    } label: {
                        SidebarItem(pane: pane, count: count(for: pane), isSelected: pane == selection)
                            .background {
                                if pane == selection {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(Color.ink.opacity(0.07))
                                        .matchedGeometryEffect(id: "selection", in: namespace)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(KeyEquivalent(pane.key))
                    .accessibilityLabel(pane.rawValue)
                    .accessibilityAddTraits(pane == selection ? .isSelected : [])
                }
            }
            .padding(.horizontal, 10)
            Spacer()
            Hairline()
            DefaultBrowserStatus().padding(.horizontal, 18).frame(height: 44)
        }
    }

    private func count(for pane: SettingsPane) -> Int? {
        switch pane {
        case .general: nil
        case .rules: settings.configuration.rules.count
        case .browsers:
            PickerEntry.entries(browsers: catalog.browsers, preferences: settings.configuration.entries)
                .count { !$0.isHidden }
        }
    }
}

private struct SidebarItem: View {
    let pane: SettingsPane
    let count: Int?
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: pane.symbol)
                .font(.system(size: 13))
                .foregroundStyle(isSelected ? Color.iris : .inkMuted)
                .frame(width: 18)
            Text(pane.rawValue).font(.system(size: 13)).opacity(isSelected ? 1 : 0.85)
            Spacer(minLength: 0)
            if let count {
                Text("\(count)").font(.system(size: 11).monospacedDigit()).foregroundStyle(Color.inkFaint)
            }
            KeyCaps("⌘", String(pane.key))
        }
        .padding(.horizontal, 8)
        .frame(height: 30)
        .contentShape(.rect)
        .focusShape()
    }
}

private struct DefaultBrowserStatus: View {
    @Environment(DefaultBrowser.self) private var defaultBrowser

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(defaultBrowser.isCurrent ? Color.success : .warning)
                .frame(width: 6, height: 6)
            Text(defaultBrowser.isCurrent ? "Routing links" : "Not the default browser")
                .font(.system(size: 12, weight: .medium))
                .opacity(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct SaveErrorBanner: View {
    let error: String

    var body: some View {
        Label("Your changes couldn’t be saved. \(error)", systemImage: "exclamationmark.triangle.fill")
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(Color.warning)
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.warning.opacity(0.1))
    }
}

/// The fixed title above a pane's content.
struct PaneHeader<Trailing: View>: View {
    let title: String
    var caption: String?
    @ViewBuilder let trailing: Trailing

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text(title).font(.system(size: 13, weight: .semibold)).accessibilityAddTraits(.isHeader)
                if let caption {
                    Text(caption).font(.system(size: 12)).foregroundStyle(Color.inkMuted).lineLimit(1)
                }
                Spacer(minLength: 0)
                trailing
            }
            .padding(.leading, 24)
            .padding(.trailing, 14)
            .frame(height: 48)
            Hairline()
        }
    }
}
