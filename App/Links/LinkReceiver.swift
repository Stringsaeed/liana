import AppKit
import LianaKit

/// Receives links from the system.
@MainActor
final class LinkReceiver: NSObject {
    typealias Handler = (_ links: [IncomingLink], _ askFirst: Bool) -> Void

    private let sourceResolver: SourceAppResolver
    private let handler: Handler

    init(sourceResolver: SourceAppResolver, handler: @escaping Handler) {
        self.sourceResolver = sourceResolver
        self.handler = handler
    }

    /// Handles the Apple event directly because `application(_:open:)` doesn't say who sent the link.
    func start() {
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleGetURL),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    func receive(_ urls: [URL]) {
        let receivedAt = ContinuousClock.now
        let source = sourceResolver.source(of: NSAppleEventManager.shared().currentAppleEvent)
        deliver(urls, source: source, receivedAt: receivedAt)
    }

    func receiveHandoff(_ url: URL) {
        deliver([url], source: nil, receivedAt: .now)
    }

    @objc private func handleGetURL(_ event: NSAppleEventDescriptor, withReplyEvent reply: NSAppleEventDescriptor) {
        let receivedAt = ContinuousClock.now
        guard let string = event.paramDescriptor(forKeyword: keyDirectObject)?.stringValue,
              let url = LinkParser.url(from: string)
        else {
            Log.links.error("Ignored a link that isn't a valid URL")
            return
        }
        deliver([url], source: sourceResolver.source(of: event), receivedAt: receivedAt)
    }

    /// Holding Shift while clicking a link skips the rules.
    private func deliver(_ urls: [URL], source: SourceApp?, receivedAt: ContinuousClock.Instant) {
        let askFirst = NSEvent.modifierFlags.contains(.shift)
        handler(urls.map { IncomingLink(url: $0, source: source, receivedAt: receivedAt) }, askFirst)
    }
}
