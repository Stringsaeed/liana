import SwiftUI
import LianaKit

/// Chooses between asking, a browser, and a browser profile.
struct DestinationPicker: View {
    let title: String
    @Binding var selection: RouteAction
    @Environment(BrowserCatalog.self) private var catalog

    var body: some View {
        MenuButton {
            Picker(title, selection: $selection) {
                Label("Ask me", systemImage: "hand.point.up.left").tag(RouteAction.ask)
                // Without this, a destination that has disappeared couldn't be shown as the current one.
                if !isSelectionAvailable {
                    Text(DestinationTitle.text(for: selection, in: catalog)).tag(selection)
                }
                ForEach(catalog.browsers) { browser in
                    Section(browser.name) {
                        option(browser.name, icon: browser, Destination(browserID: browser.id))
                        ForEach(browser.selectableProfiles) { profile in
                            option(profile.name, icon: browser, Destination(browserID: browser.id, profileID: profile.id))
                        }
                    }
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            DestinationLabel(action: selection)
        }
        .accessibilityLabel(title)
        .accessibilityValue(DestinationTitle.text(for: selection, in: catalog))
    }

    private var isSelectionAvailable: Bool {
        guard let destination = selection.destination else { return true }
        if case .available(let browser) = catalog.browsers.availability(of: destination) {
            return destination.profileID == nil || !browser.selectableProfiles.isEmpty
        }
        return false
    }

    private func option(_ title: String, icon browser: Browser, _ destination: Destination) -> some View {
        Label {
            Text(destination.profileID == nil ? title : "\(browser.name) – \(title)")
        } icon: {
            Image(nsImage: catalog.icon(for: browser)).resizable().frame(width: 16, height: 16)
        }
        .tag(RouteAction.open(destination: destination))
    }
}

/// Where links go: the browser's icon and name, or “Ask me”.
struct DestinationLabel: View {
    let action: RouteAction
    @Environment(BrowserCatalog.self) private var catalog

    var body: some View {
        HStack(spacing: 7) {
            if let browser = catalog.browsers.first(where: { $0.id == action.destination?.browserID }) {
                Image(nsImage: catalog.icon(for: browser)).resizable().frame(width: 18, height: 18)
            } else {
                Image(systemName: action == .ask ? "hand.point.up.left" : "questionmark.app.dashed")
                    .foregroundStyle(Color.inkMuted)
            }
            Text(DestinationTitle.text(for: action, in: catalog))
                .foregroundStyle(DestinationTitle.isMissing(action, in: catalog) ? Color.danger : .ink)
                .lineLimit(1)
        }
        .font(.system(size: 12, weight: .medium))
    }
}

@MainActor
enum DestinationTitle {
    static func text(for action: RouteAction, in catalog: BrowserCatalog) -> String {
        guard let destination = action.destination else { return "Ask me" }
        switch catalog.browsers.availability(of: destination) {
        case .missingBrowser:
            return "Browser not installed"
        case .missingProfile(let browser):
            return "\(browser.name) – missing profile"
        case .available(let browser):
            let profile = browser.profiles.first { $0.id == destination.profileID }
            return profile.map { "\(browser.name) – \($0.name)" } ?? browser.name
        }
    }

    static func isMissing(_ action: RouteAction, in catalog: BrowserCatalog) -> Bool {
        guard let destination = action.destination else { return false }
        if case .available = catalog.browsers.availability(of: destination) { return false }
        return true
    }
}
