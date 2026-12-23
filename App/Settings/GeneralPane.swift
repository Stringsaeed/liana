import ServiceManagement
import SwiftUI
import LianaKit

struct GeneralPane: View {
    @Environment(SettingsModel.self) private var settings
    @Environment(DefaultBrowser.self) private var defaultBrowser

    var body: some View {
        @Bindable var settings = settings
        PaneHeader(title: "General") {}
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                SettingsGroup(title: "Links") {
                    SettingsRow(
                        title: "Default browser",
                        caption: defaultBrowser.isCurrent
                            ? "Links you click go through Liana."
                            : "Liana only sees links once it’s your default browser."
                    ) {
                        if defaultBrowser.isCurrent {
                            Label("Active", systemImage: "checkmark")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Color.success)
                        } else {
                            Button("Make Default…") { Task { await defaultBrowser.makeCurrent() } }
                                .buttonStyle(.raised(.primary))
                        }
                    }
                    Hairline()
                    SettingsRow(title: "When no rule matches") {
                        DestinationPicker(title: "When no rule matches", selection: $settings.configuration.fallback)
                    }
                }

                SettingsGroup(title: "Picker") {
                    SettingsRow(title: "Position", caption: "Where the picker appears when you click a link.") {
                        Segmented(title: "Position", selection: $settings.configuration.pickerPosition, options: [
                            (.pointer, "At the pointer"), (.center, "Screen center"),
                        ])
                    }
                    Hairline()
                    shortcut("Open in that browser") {
                        KeyCap("1")
                        note("–")
                        KeyCap("9")
                        note("or a letter you assign")
                    }
                    shortcut("Choose, then open") {
                        KeyCaps("↑", "↓")
                        KeyCap("↩")
                    }
                    shortcut("Always open this site there") { note("Hold"); KeyCap("⌘") }
                    shortcut("Open in the background") { note("Hold"); KeyCap("⌥") }
                    shortcut("Copy the link") { KeyCaps("⌘", "C") }
                    shortcut("Skip the link") { KeyCap("esc") }
                    shortcut("Skip the rules and show the picker") { note("Click a link holding"); KeyCap("⇧") }
                        .padding(.bottom, 8)
                }

                SettingsGroup(title: "App") { LoginItemRow() }
            }
            .frame(maxWidth: 640)
            .padding(.horizontal, 32)
            .padding(.vertical, 28)
            .frame(maxWidth: .infinity)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            defaultBrowser.refresh()
        }
    }

    private func shortcut(_ action: String, @ViewBuilder keys: () -> some View) -> some View {
        HStack(spacing: 6) {
            Text(action).font(.system(size: 12.5)).foregroundStyle(Color.inkMuted)
            Spacer()
            keys()
        }
        .frame(height: 30)
        .padding(.top, action == "Open in that browser" ? 8 : 0)
        .accessibilityElement(children: .combine)
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.system(size: 12)).foregroundStyle(Color.inkFaint)
    }
}

private struct LoginItemRow: View {
    @State private var status = SMAppService.mainApp.status
    @State private var error: String?

    var body: some View {
        SettingsRow(title: "Open at login", caption: caption) {
            Switch("Open at login", isOn: Binding(get: { status == .enabled }, set: update))
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            status = SMAppService.mainApp.status
        }
    }

    private var caption: String {
        if let error { return error }
        return status == .requiresApproval
            ? "Allow Liana in System Settings › General › Login Items."
            : "Keeps the first link after a restart as fast as the rest."
    }

    private func update(isEnabled: Bool) {
        do {
            if isEnabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
        status = SMAppService.mainApp.status
        if status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
    }
}
