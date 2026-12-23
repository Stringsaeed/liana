import Foundation
import Testing
@testable import LianaKit

@Suite struct ConfigurationTests {
    private func withStore(_ body: (ConfigurationStore) throws -> Void) throws {
        let directory = URL.temporaryDirectory.appending(path: "liana-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        try body(ConfigurationStore(directory: directory))
    }

    @Test func roundTrips() throws {
        var configuration = Configuration()
        configuration.rules = [Rule(
            patterns: [URLPattern("a.com"), URLPattern("^x", syntax: .regex)],
            sourceApps: [SourceApp(id: "com.apple.mail", name: "Mail")],
            schedule: .workHours,
            action: .open(destination: Destination(browserID: "chrome", profileID: "Work"))
        )]
        configuration.fallback = .open(destination: Destination(browserID: "safari"))
        configuration.pickerPosition = .center
        try withStore { store in
            try store.save(configuration)
            #expect(store.load() == configuration)
        }
    }

    @Test func missingFileAndMissingKeysUseDefaults() throws {
        try withStore { store in
            #expect(store.load() == Configuration())
            try store.save(Configuration())
            try Data("{}".utf8).write(to: store.fileURL)
            #expect(store.load() == Configuration())
        }
    }

    @Test(arguments: ["not json", #"{"version": 999}"#])
    func unreadableFileIsSetAside(contents: String) throws {
        try withStore { store in
            try store.save(Configuration())
            try Data(contents.utf8).write(to: store.fileURL)
            #expect(store.load() == Configuration())

            let files = try FileManager.default.contentsOfDirectory(
                at: store.fileURL.deletingLastPathComponent(), includingPropertiesForKeys: nil
            )
            #expect(files.count == 1)
            #expect(try String(contentsOf: #require(files.first), encoding: .utf8) == contents)
        }
    }

    @Test func rememberReplacesTheEarlierChoiceAndGoesFirst() {
        var configuration = Configuration()
        let scheduled = Rule(patterns: [URLPattern("a.com")], schedule: .workHours)
        configuration.rules = [scheduled]
        configuration.remember(host: "a.com", destination: Destination(browserID: "one"))
        configuration.remember(host: "a.com", destination: Destination(browserID: "two"))
        #expect(configuration.rules.map(\.action.destination?.browserID) == ["two", nil])
        #expect(configuration.rules.last == scheduled)
    }

    @Test func arrangingKeepsUninstalledBrowsers() {
        let gone = EntryPreference(destination: Destination(browserID: "gone"), shortcut: "g")
        let safari = Browser(id: "safari", name: "Safari", appURL: URL(filePath: "/Applications/Safari.app"))
        var configuration = Configuration()
        configuration.entries = [gone]
        configuration.arrange([PickerEntry(browser: safari, isHidden: true)])
        #expect(configuration.entries == [
            EntryPreference(destination: Destination(browserID: "safari"), isHidden: true), gone,
        ])
    }
}
