import Foundation
import LianaKit

/// Keeps the last known profiles so the first picker after launch is complete without reading
/// other apps' files.
struct ProfileCache: Sendable {
    typealias Contents = [Browser.ID: [BrowserProfile]]

    private let fileURL: URL

    init(directory: URL) {
        fileURL = directory.appending(path: "profiles.json")
    }

    func load() -> Contents {
        guard let data = try? Data(contentsOf: fileURL) else { return [:] }
        return (try? JSONDecoder().decode(Contents.self, from: data)) ?? [:]
    }

    func save(_ contents: Contents) {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true
            )
            try JSONEncoder().encode(contents).write(to: fileURL, options: .atomic)
        } catch {
            Log.browsers.error("Couldn't cache profiles: \(error.localizedDescription)")
        }
    }
}
