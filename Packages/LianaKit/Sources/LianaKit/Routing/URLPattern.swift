import Foundation

/// What the user typed to describe a set of links.
public struct URLPattern: Codable, Hashable, Sendable {
    public enum Syntax: String, Codable, CaseIterable, Sendable {
        /// `github.com`, `*.example.com`, `github.com/acme`, `localhost:3000`
        case address
        /// A regular expression tested against the whole URL.
        case regex
    }

    public var syntax: Syntax
    public var text: String

    public init(_ text: String, syntax: Syntax = .address) {
        self.syntax = syntax
        self.text = text
    }

    /// Why the pattern can't be used, or `nil` when it is valid.
    public var problem: URLPatternError? {
        do {
            _ = try URLMatcher(self)
            return nil
        } catch {
            return error
        }
    }
}

public enum URLPatternError: Error, Hashable, Sendable {
    case empty
    case invalidAddress
    case queryNotSupported
    case invalidRegex

    public var message: String {
        switch self {
        case .empty: "Enter a domain, such as github.com."
        case .invalidAddress: "This isn’t a valid address. Try github.com or github.com/acme."
        case .queryNotSupported: "Addresses can’t include ? or #. Use a regular expression instead."
        case .invalidRegex: "This regular expression isn’t valid."
        }
    }
}

/// A `URLPattern` compiled once so matching a link does no parsing.
struct URLMatcher: Sendable {
    private enum Kind: Sendable {
        case address(AddressMatcher)
        case regex(NSRegularExpression)
    }

    private let kind: Kind

    init(_ pattern: URLPattern) throws(URLPatternError) {
        let text = pattern.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw .empty }

        switch pattern.syntax {
        case .address:
            kind = .address(try AddressMatcher(text))
        case .regex:
            guard let regex = try? NSRegularExpression(pattern: text, options: .caseInsensitive) else {
                throw .invalidRegex
            }
            kind = .regex(regex)
        }
    }

    func matches(_ url: URL) -> Bool {
        switch kind {
        case .address(let matcher):
            return matcher.matches(url)
        case .regex(let regex):
            let string = url.absoluteString
            return regex.firstMatch(in: string, range: NSRange(string.startIndex..., in: string)) != nil
        }
    }
}

/// Matches parsed URL components, never substrings, so `github.com` can't match `github.com.evil.com`.
private struct AddressMatcher: Sendable {
    private enum Host: Sendable {
        case domain(String)
        case subdomains(of: String)
        case wildcard(Wildcard)

        func matches(_ host: String) -> Bool {
            switch self {
            case .domain(let domain): host == domain || host.hasSuffix("." + domain)
            case .subdomains(let domain): host.hasSuffix("." + domain)
            case .wildcard(let wildcard): wildcard.matches(host)
            }
        }
    }

    private struct Path: Sendable {
        let exact: Wildcard
        let descendants: Wildcard

        func matches(_ path: String) -> Bool {
            exact.matches(path) || descendants.matches(path)
        }
    }

    private let scheme: String?
    private let host: Host
    private let port: Int?
    private let path: Path?

    init(_ text: String) throws(URLPatternError) {
        guard !text.contains(where: { $0 == "?" || $0 == "#" }) else { throw .queryNotSupported }
        guard !text.contains(where: \.isWhitespace) else { throw .invalidAddress }

        let schemeRange = text.range(of: "://")
        scheme = schemeRange.map { text[..<$0.lowerBound].lowercased() }
        if let scheme, scheme != "http", scheme != "https" { throw .invalidAddress }

        let address = schemeRange.map { String(text[$0.upperBound...]) } ?? text
        guard let url = URL(string: "https://" + address), let host = url.routingHost else {
            throw .invalidAddress
        }

        port = url.port
        self.host = Self.host(from: host)
        path = Self.path(from: url)
    }

    func matches(_ url: URL) -> Bool {
        guard let urlHost = url.routingHost, host.matches(urlHost) else { return false }
        if let scheme, scheme != url.scheme?.lowercased() { return false }
        if let port, port != url.effectivePort { return false }
        guard let path else { return true }
        return path.matches(url.standardized.path(percentEncoded: false))
    }

    private static func host(from text: String) -> Host {
        if text.hasPrefix("*."), !text.dropFirst(2).contains("*") {
            return .subdomains(of: String(text.dropFirst(2)))
        }
        return text.contains("*") ? .wildcard(Wildcard(text)) : .domain(text)
    }

    /// `/acme`, `/acme/` and `/acme/*` all mean "acme and everything below it".
    private static func path(from url: URL) -> Path? {
        var path = url.path(percentEncoded: false)
        if path.hasSuffix("/*") { path.removeLast(2) }
        while path.hasSuffix("/") { path.removeLast() }
        guard !path.isEmpty else { return nil }
        return Path(exact: Wildcard(path), descendants: Wildcard(path + "/*"))
    }
}
