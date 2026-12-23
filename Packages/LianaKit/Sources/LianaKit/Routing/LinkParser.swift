import Foundation

public enum LinkParser {
    /// Parses a raw link the way a browser would.
    ///
    /// Browsers treat `\` as `/` in web addresses while Foundation does not, so without this step
    /// `https://evil.com\@github.com` would be routed as github.com but opened as evil.com.
    public static func url(from string: String) -> URL? {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let lowercased = trimmed.lowercased()
        guard lowercased.hasPrefix("http:") || lowercased.hasPrefix("https:") else {
            return URL(string: trimmed)
        }
        let suffixStart = trimmed.firstIndex { $0 == "?" || $0 == "#" } ?? trimmed.endIndex
        let address = trimmed[..<suffixStart].replacingOccurrences(of: "\\", with: "/")
        return URL(string: address + trimmed[suffixStart...])
    }
}

extension URL {
    public var isWebLink: Bool {
        let scheme = scheme?.lowercased()
        return scheme == "http" || scheme == "https"
    }

    /// Lowercased host without a trailing dot or a leading `www.`. International domains are in their
    /// encoded `xn--` form, whichever way the link spelled them.
    public var routingHost: String? {
        guard var host = host(percentEncoded: false)?.lowercased(), !host.isEmpty else { return nil }
        if host.hasSuffix(".") { host.removeLast() }
        if host.hasPrefix("www."), host.dropFirst(4).contains(".") { host.removeFirst(4) }
        return host.isEmpty ? nil : host
    }

    var effectivePort: Int? {
        if let port { return port }
        switch scheme?.lowercased() {
        case "http": return 80
        case "https": return 443
        default: return nil
        }
    }
}
