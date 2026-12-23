import Foundation
import LianaKit

/// A link on its way to a browser.
struct IncomingLink {
    let url: URL
    var source: SourceApp?
    /// When the system delivered the link, for the timings in the log.
    var receivedAt = ContinuousClock.now
}

/// Splits a link into the part people check first and the rest.
struct LinkText {
    let host: String
    let detail: String

    init(_ url: URL) {
        guard url.isWebLink, let host = url.host(percentEncoded: false) else {
            self.host = url.isFileURL ? url.lastPathComponent : url.absoluteString
            detail = ""
            return
        }
        let port = url.port.map { ":\($0)" } ?? ""
        let path = url.path(percentEncoded: false)
        let query = url.query(percentEncoded: true).map { "?" + $0 } ?? ""
        self.host = (host.hasPrefix("www.") ? String(host.dropFirst(4)) : host) + port
        detail = path == "/" ? query : path + query
    }
}
