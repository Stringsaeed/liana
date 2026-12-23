import SwiftUI
import LianaKit

/// Offers two ways forward when macOS blocks access to a browser's profile list: describe the profiles
/// by hand, which always works, or allow access in System Settings.
struct UnreadableProfilesNotice: View {
    let browsers: [Browser]
    @Environment(BrowserCatalog.self) private var catalog
    @Environment(SettingsModel.self) private var settings
    @Environment(\.openURL) private var openURL
    @State private var browserToExtend: Browser?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Image(systemName: "lock.fill").font(.system(size: 11)).foregroundStyle(Color.warning)
                VStack(alignment: .leading, spacing: 1) {
                    Text("macOS doesn’t let Liana see profiles in \(browsers.map(\.name).formatted()).")
                        .font(.system(size: 13, weight: .medium))
                    Caption("Add the profiles you need yourself, or see if you can allow access under Files & Folders.")
                }
            }
            ForEach(browsers) { browser in
                ForEach(settings.configuration.manualProfiles[browser.id] ?? []) { profile in
                    HStack(spacing: 8) {
                        Text("\(browser.name) – \(profile.name)").font(.system(size: 12))
                        Text(profile.id).font(.mono(11)).foregroundStyle(Color.inkMuted)
                        RemoveButton { remove(profile, from: browser) }
                    }
                    .frame(height: 22)
                }
            }
            HStack(spacing: 8) {
                MenuButton {
                    ForEach(browsers) { browser in
                        Button("\(browser.name)…") { browserToExtend = browser }
                    }
                } label: {
                    Text("Add Profile")
                }
                Button("Open Privacy Settings…") { openURL(Self.privacySettingsURL) }
                Button("Check Again") { catalog.refresh() }
            }
            .buttonStyle(.raised)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .sheet(item: $browserToExtend) { browser in
            ManualProfileEditor(browser: browser) { add($0, to: browser) }
        }
    }

    private static let privacySettingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_FilesAndFolders"
    )!

    private func add(_ profile: BrowserProfile, to browser: Browser) {
        remove(profile, from: browser)
        settings.configuration.manualProfiles[browser.id, default: []].append(profile)
    }

    private func remove(_ profile: BrowserProfile, from browser: Browser) {
        settings.configuration.manualProfiles[browser.id]?.removeAll { $0.id == profile.id }
    }
}

private struct ManualProfileEditor: View {
    let browser: Browser
    let onAdd: (BrowserProfile) -> Void
    @State private var name = ""
    @State private var identifier = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SheetLayout(title: "Add a \(browser.name) Profile") {
            SettingsGroup(title: "Profile", caption: help) {
                SettingsRow(title: "Name") {
                    WellField(title: "Name", prompt: "Work", text: $name).frame(width: 200)
                }
                Hairline()
                SettingsRow(title: isChromium ? "Folder" : "Profile name") {
                    WellField(
                        title: isChromium ? "Folder" : "Profile name",
                        prompt: isChromium ? "Profile 1" : "default-release",
                        text: $identifier,
                        font: .mono(12)
                    )
                    .frame(width: 200)
                }
            }
        } buttons: {
            Spacer()
            Button("Cancel", role: .cancel) { dismiss() }
                .buttonStyle(.raised)
                .keyboardShortcut(.cancelAction)
            Button("Add") {
                onAdd(BrowserProfile(id: trimmed(identifier), name: trimmed(name)))
                dismiss()
            }
            .buttonStyle(.raised(.primary))
            .keyboardShortcut(.defaultAction)
            .disabled(trimmed(name).isEmpty || trimmed(identifier).isEmpty)
        }
        .frame(width: 460, height: 330)
    }

    private var isChromium: Bool {
        if case .chromium = BrowserFamily(browserID: browser.id) { true } else { false }
    }

    private var help: String {
        isChromium
            ? "In that profile, open chrome://version and copy the last part of “Profile Path”. It has to match exactly, or the browser creates a new profile."
            : "Open about:profiles in the browser and copy the profile’s name exactly."
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
