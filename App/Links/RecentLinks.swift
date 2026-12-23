import Foundation

/// The last few links, so one that was dismissed by accident can be reopened. Never written to disk.
@MainActor
final class RecentLinks {
    private static let limit = 10
    private(set) var urls: [URL] = []

    func add(_ url: URL) {
        urls.removeAll { $0 == url }
        urls.insert(url, at: 0)
        urls = Array(urls.prefix(Self.limit))
    }
}
