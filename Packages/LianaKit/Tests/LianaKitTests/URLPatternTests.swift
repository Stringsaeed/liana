import Foundation
import Testing
@testable import LianaKit

@Suite struct URLPatternTests {
    private func matches(_ pattern: String, _ link: String, syntax: URLPattern.Syntax = .address) throws -> Bool {
        let url = try #require(LinkParser.url(from: link))
        return try URLMatcher(URLPattern(pattern, syntax: syntax)).matches(url)
    }

    @Test(arguments: [
        ("github.com", "https://github.com"),
        ("github.com", "http://github.com/acme?tab=1#top"),
        ("github.com", "https://gist.github.com/x"),
        ("github.com", "https://GitHub.com./x"),
        ("GitHub.com", "https://github.com"),
        ("github.com", "https://www.github.com"),
        ("www.github.com", "https://github.com"),
        ("https://github.com/", "https://github.com/acme"),
        ("*.example.com", "https://a.b.example.com"),
        ("google.*", "https://google.co.uk"),
        ("github.com/acme", "https://github.com/acme"),
        ("github.com/acme", "https://github.com/ACME/repo"),
        ("github.com/acme/*", "https://github.com/acme/repo"),
        ("github.com/*/issues", "https://github.com/acme/issues/12"),
        ("localhost:3000", "http://localhost:3000/path"),
        ("example.com:443", "https://example.com"),
        ("bücher.de", "https://bücher.de/x"),
        ("bücher.de", "https://xn--bcher-kva.de/x"),
        ("example.com/a b".replacingOccurrences(of: " ", with: "%20"), "https://example.com/a%20b"),
    ])
    func accepts(pattern: String, link: String) throws {
        #expect(try matches(pattern, link))
    }

    @Test(arguments: [
        ("github.com", "https://github.com.evil.com"),
        ("github.com", "https://notgithub.com"),
        ("github.com", "https://evil.com/github.com"),
        ("github.com", "https://evil.com/?u=github.com"),
        ("github.com", "https://github.com@evil.com"),
        ("github.com", "https://evil.com\\@github.com"),
        ("*.example.com", "https://example.com"),
        ("github.com/acme", "https://github.com/acme-corp"),
        ("github.com/acme", "https://github.com/acme/../evil"),
        ("github.com/acme", "https://github.com"),
        ("http://example.com", "https://example.com"),
        ("localhost:3000", "http://localhost:4000"),
        ("github.com", "file:///tmp/github.com/index.html"),
    ])
    func rejects(pattern: String, link: String) throws {
        #expect(try !matches(pattern, link))
    }

    @Test func regexSeesTheWholeURL() throws {
        #expect(try matches("[?&]env=staging", "https://a.com/x?env=staging", syntax: .regex))
        #expect(try !matches("^http:", "https://a.com", syntax: .regex))
    }

    @Test func reportsProblems() {
        #expect(URLPattern("  ").problem == .empty)
        #expect(URLPattern("a b.com").problem == .invalidAddress)
        #expect(URLPattern("ftp://a.com").problem == .invalidAddress)
        #expect(URLPattern("a.com?x=1").problem == .queryNotSupported)
        #expect(URLPattern("(", syntax: .regex).problem == .invalidRegex)
        #expect(URLPattern("a.com").problem == nil)
    }

    @Test func manyWildcardsStayFast() {
        let wildcard = Wildcard(String(repeating: "*a", count: 40) + "b")
        let elapsed = ContinuousClock().measure {
            #expect(!wildcard.matches(String(repeating: "a", count: 4000)))
        }
        #expect(elapsed < .seconds(2))
    }
}
