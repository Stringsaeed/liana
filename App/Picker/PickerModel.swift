import Observation
import LianaKit

/// The state the picker shows for one link.
@MainActor
@Observable
final class PickerModel {
    private(set) var link: IncomingLink?
    private(set) var entries: [PickerEntry] = []
    private(set) var notice: String?
    var waitingCount = 0
    var mode = PickerMode.open
    private(set) var selection = 0

    var canAlwaysOpen: Bool { link?.url.isWebLink == true && link?.url.routingHost != nil }

    func show(_ link: IncomingLink, entries: [PickerEntry], notice: String?) {
        self.link = link
        self.entries = entries
        self.notice = notice
        selection = 0
    }

    func select(_ index: Int) {
        guard entries.indices.contains(index), index != selection else { return }
        selection = index
    }

    func moveSelection(by offset: Int) {
        guard !entries.isEmpty else { return }
        selection = (selection + offset + entries.count) % entries.count
    }

    func index(for key: PickerKey) -> Int? {
        switch key {
        case .position(let index): entries.indices.contains(index) ? index : nil
        case .letter(let letter): entries.firstIndex { $0.shortcut == letter }
        }
    }
}
