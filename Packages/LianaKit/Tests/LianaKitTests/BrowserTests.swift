import Foundation
import Testing
@testable import LianaKit

@Suite struct BrowserTests {
    private func browser(_ id: String, path: String = "/Applications/A.app", profiles: [String] = []) -> Browser {
        Browser(
            id: id, name: id, appURL: URL(filePath: path),
            profiles: profiles.map { BrowserProfile(id: $0, name: $0) }
        )
    }

    @Test func readsChromiumProfiles() throws {
        let json = """
        {"profile":{"info_cache":{
          "Profile 10":{"name":"Side"},
          "Profile 2":{"name":"Work","profile_highlight_color":-2037249},
          "Default":{"name":"Personal","profile_color_seed":-16776961,"profile_highlight_color":-1},
          "Guest Profile":{"name":"Guest"}
        }},"other":1}
        """
        let profiles = try BrowserFamily.chromium(dataDirectory: "").parseProfiles(Data(json.utf8))
        #expect(profiles.map(\.id) == ["Default", "Profile 2", "Profile 10"])
        #expect(profiles.map(\.name) == ["Personal", "Work", "Side"])
        #expect(profiles.map(\.color) == [0x0000FF, 0xE0E9FF, nil])
    }

    @Test func newChromiumInstallHasNoProfiles() throws {
        #expect(try ChromiumProfiles.parse(Data(#"{"browser":{}}"#.utf8)).isEmpty)
        #expect(throws: (any Error).self) { try ChromiumProfiles.parse(Data("cut off {".utf8)) }
    }

    @Test func distinguishesChromiumProfilesWithTheSameName() throws {
        let json = #"{"profile":{"info_cache":{"Default":{"name":"Me"},"Profile 1":{"name":"Me"}},"profiles_order":["Profile 1","Default"]}}"#
        let profiles = try ChromiumProfiles.parse(Data(json.utf8))
        #expect(profiles.map(\.name) == ["Me (Profile 1)", "Me (Default)"])
    }

    @Test func readsFirefoxProfiles() {
        let ini = "[Install4F]\nDefault=x\n\n[Profile1]\r\nName=default\r\nPath=a\r\n[Profile0]\nName=Work = 1\n[General]\nName=no\n"
        #expect(FirefoxProfiles.parse(Data(ini.utf8)).map(\.id) == ["default", "Work = 1"])
    }

    @Test func buildsLaunchArguments() throws {
        let url = URL(string: "https://a.com/?q=1&r=2")!
        let chrome = try #require(BrowserFamily(browserID: "com.google.Chrome"))
        #expect(chrome.launchArguments(profileID: "Profile 2", url: url) == ["--profile-directory=Profile 2", "https://a.com/?q=1&r=2"])
        #expect(BrowserFamily(browserID: "com.apple.Safari") == nil)
    }

    @Test func detectsMissingDestinations() {
        let chrome = browser("chrome", profiles: ["Default"])
        #expect([chrome].availability(of: Destination(browserID: "chrome")) == .available(chrome))
        #expect([chrome].availability(of: Destination(browserID: "chrome", profileID: "Gone")) == .missingProfile(chrome))
        #expect([chrome].availability(of: Destination(browserID: "gone")) == .missingBrowser)
    }

    @Test func entriesFollowPreferencesThenDiscoveryOrder() {
        let browsers = [
            browser("safari"),
            browser("chrome", profiles: ["Default", "Work"]),
            browser("single", profiles: ["Default"]),
            browser("testing", path: "/Users/x/Library/Caches/T.app"),
        ]
        let entries = PickerEntry.entries(browsers: browsers, preferences: [
            EntryPreference(destination: Destination(browserID: "chrome", profileID: "Work"), shortcut: "w"),
            EntryPreference(destination: Destination(browserID: "uninstalled")),
            EntryPreference(destination: Destination(browserID: "safari"), isHidden: true),
        ])
        #expect(entries.map(\.destination) == [
            Destination(browserID: "chrome", profileID: "Work"),
            Destination(browserID: "safari"),
            Destination(browserID: "chrome", profileID: "Default"),
            Destination(browserID: "single"),
            Destination(browserID: "testing"),
        ])
        #expect(entries.map(\.isHidden) == [false, true, false, false, true])
        #expect(entries.first?.shortcut == "w")
    }

    @Test func otherLinkPickersAreHiddenByDefault() {
        #expect(!browser("com.browserosaurus").isShownByDefault)
        #expect(browser("com.apple.Safari").isShownByDefault)
    }

    @Test func incompleteProfileListsKeepThePlainBrowser() {
        var chrome = browser("chrome", profiles: ["Work"])
        #expect(PickerEntry.entries(browsers: [chrome], preferences: []).map(\.profile?.id) == [nil])
        chrome.isProfileListComplete = false
        #expect(PickerEntry.entries(browsers: [chrome], preferences: []).map(\.profile?.id) == [nil, "Work"])
    }
}
