import AppKit
import Observation
import LianaKit

/// The icons of apps that links came from.
///
/// macOS can take 60 ms to produce an icon it hasn't used lately, so the picker never waits for one:
/// it appears without, and the icon follows.
@MainActor
@Observable
final class SourceAppIcons {
    private var icons: [SourceApp.ID: NSImage] = [:]
    @ObservationIgnored private var requested: Set<SourceApp.ID> = []

    func icon(for app: SourceApp) -> NSImage? {
        if requested.insert(app.id).inserted { load(app.id) }
        return icons[app.id]
    }

    private func load(_ id: SourceApp.ID) {
        Task {
            icons[id] = await Task.detached(priority: .userInitiated) {
                NSWorkspace.shared.urlForApplication(withBundleIdentifier: id).map { AppIcon.load(for: $0) }
            }.value
        }
    }
}
