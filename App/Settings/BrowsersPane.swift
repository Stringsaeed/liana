import SwiftUI
import LianaKit

struct BrowsersPane: View {
    @Environment(SettingsModel.self) private var settings
    @Environment(BrowserCatalog.self) private var catalog

    var body: some View {
        PaneHeader(title: "Browsers", caption: "Drag to reorder. The first nine open with 1 – 9.") {}
        list
        if !unreadable.isEmpty {
            Hairline()
            UnreadableProfilesNotice(browsers: unreadable)
        }
    }

    private var list: some View {
        let entries = entries
        return List {
            ForEach(entries) { entry in
                BrowserRow(
                    entry: entry,
                    icon: catalog.icon(for: entry.browser),
                    onToggle: { update(entry) { $0.isHidden.toggle() } },
                    onShortcut: { assign($0, to: entry) }
                )
                .cardRow(isFirst: entry.id == entries.first?.id, isLast: entry.id == entries.last?.id)
            }
            .onMove { source, destination in
                var entries = entries
                entries.move(fromOffsets: source, toOffset: destination)
                settings.configuration.arrange(entries)
            }
        }
        .cardList()
    }

    private var entries: [PickerEntry] {
        PickerEntry.entries(browsers: catalog.browsers, preferences: settings.configuration.entries)
    }

    private var unreadable: [Browser] {
        catalog.browsers.filter { catalog.unreadableBrowserIDs.contains($0.id) }
    }

    private func update(_ entry: PickerEntry, _ change: (inout PickerEntry) -> Void) {
        var entries = entries
        guard let index = entries.firstIndex(where: { $0.id == entry.id }) else { return }
        change(&entries[index])
        settings.configuration.arrange(entries)
    }

    /// A letter opens one entry, so assigning it takes it away from any other.
    private func assign(_ letter: String?, to entry: PickerEntry) {
        var entries = entries
        for index in entries.indices {
            if entries[index].id == entry.id {
                entries[index].shortcut = letter
            } else if letter != nil, entries[index].shortcut == letter {
                entries[index].shortcut = nil
            }
        }
        settings.configuration.arrange(entries)
    }
}

private struct BrowserRow: View {
    let entry: PickerEntry
    let icon: NSImage
    let onToggle: () -> Void
    let onShortcut: (String?) -> Void

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 12) {
                Image(nsImage: icon).resizable().frame(width: 28, height: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(entry.profile?.name ?? entry.browser.name).font(.system(size: 13, weight: .medium))
                    if let profile = entry.profile { ProfileCaption(profile: profile, browser: entry.browser) }
                }
                Spacer(minLength: 0)
                ShortcutField(shortcut: entry.shortcut, onChange: onShortcut)
            }
            .opacity(entry.isHidden ? 0.5 : 1)
            Switch("Show in picker", isOn: Binding(get: { !entry.isHidden }, set: { _ in onToggle() }))
                .help(entry.isHidden ? "Show in the picker" : "Hide from the picker")
        }
        .frame(height: 50)
    }
}

/// Holds one letter: typing replaces it, deleting clears it.
private struct ShortcutField: View {
    let shortcut: String?
    let onChange: (String?) -> Void
    @State private var text = ""

    var body: some View {
        WellField(title: "Shortcut", prompt: "Key", text: $text, font: .system(size: 11.5, weight: .medium))
            .multilineTextAlignment(.center)
            .frame(width: 48)
            .help("A letter that opens this browser from the picker")
            .onAppear { text = shortcut?.uppercased() ?? "" }
            .onChange(of: shortcut) { text = shortcut?.uppercased() ?? "" }
            .onChange(of: text) { _, newValue in
                let letter = newValue.lowercased().last(where: { PickerKey.isLetter(String($0)) }).map(String.init)
                text = letter?.uppercased() ?? ""
                if letter != shortcut { onChange(letter) }
            }
    }
}
