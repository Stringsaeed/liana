import Foundation

public struct ConfigurationStore: Sendable {
    public let fileURL: URL

    public init(directory: URL) {
        fileURL = directory.appending(path: "config.json")
    }

    /// Never throws: an unreadable file is set aside for recovery and replaced by defaults.
    public func load() -> Configuration {
        guard let data = try? Data(contentsOf: fileURL) else { return Configuration() }
        do {
            return try JSONDecoder().decode(Configuration.self, from: data)
        } catch {
            let backupURL = fileURL.deletingLastPathComponent()
                .appending(path: "config.unreadable-\(Int(Date.now.timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: fileURL, to: backupURL)
            return Configuration()
        }
    }

    public func save(_ configuration: Configuration) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try encoder.encode(configuration).write(to: fileURL, options: .atomic)
    }
}
