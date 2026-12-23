import AppKit
import Observation
import LianaKit

/// The installed browsers and their profiles, always available from memory.
///
/// `refresh()` updates them in the background. Reading another app's files can make macOS ask for
/// permission, and that read blocks until the user answers, so each browser is read on its own and
/// nothing ever waits for it.
@MainActor
@Observable
final class BrowserCatalog {
    private(set) var browsers: [Browser]
    /// Browsers whose profile list macOS doesn't let us read.
    private(set) var unreadableBrowserIDs: Set<Browser.ID> = []

    /// Profiles to offer for browsers that couldn't be read.
    @ObservationIgnored var manualProfiles: ProfileCache.Contents {
        didSet { if manualProfiles != oldValue { update(browsers) } }
    }

    @ObservationIgnored private let cache: ProfileCache
    @ObservationIgnored private var profiles: ProfileCache.Contents
    @ObservationIgnored private var icons: [URL: NSImage] = [:]
    @ObservationIgnored private var pendingReads: Set<Browser.ID> = []
    @ObservationIgnored private var isDiscovering = false

    init(cache: ProfileCache, manualProfiles: ProfileCache.Contents) {
        self.cache = cache
        self.manualProfiles = manualProfiles
        profiles = cache.load()
        browsers = []
        update(BrowserDiscovery.installedBrowsers())
    }

    func refresh() {
        guard !isDiscovering else { return }
        isDiscovering = true
        Task {
            let found = await Task.detached(priority: .utility) { BrowserDiscovery.installedBrowsers() }.value
            isDiscovering = false
            update(found)
            for browser in found { readProfiles(of: browser.id) }
        }
    }

    func icon(for browser: Browser) -> NSImage {
        if let icon = icons[browser.appURL] { return icon }
        let icon = AppIcon.load(for: browser.appURL)
        icons[browser.appURL] = icon
        return icon
    }

    private func readProfiles(of browserID: Browser.ID) {
        guard let family = BrowserFamily(browserID: browserID), pendingReads.insert(browserID).inserted else { return }
        Task {
            let result = await Task.detached(priority: .utility) { ProfileReader.read(family) }.value
            pendingReads.remove(browserID)
            switch result {
            case .success(let found):
                unreadableBrowserIDs.remove(browserID)
                guard profiles[browserID] != found else { return }
                profiles[browserID] = found
                cache.save(profiles)
                update(browsers)
            case .failure(let error):
                Log.browsers.error("Couldn't read profiles of \(browserID, privacy: .public): \(error, privacy: .public)")
                if (error as? CocoaError)?.code == .fileReadNoPermission { unreadableBrowserIDs.insert(browserID) }
            }
        }
    }

    /// The browser's own list wins over what the user described by hand.
    private func update(_ found: [Browser]) {
        let updated = found.map { browser in
            var browser = browser
            browser.profiles = profiles[browser.id] ?? manualProfiles[browser.id] ?? []
            browser.isProfileListComplete = profiles[browser.id] != nil
            return browser
        }
        if updated != browsers { browsers = updated }
    }
}

private enum ProfileReader {
    static func read(_ family: BrowserFamily) -> Result<[BrowserProfile], any Error> {
        let url = URL.applicationSupportDirectory.appending(path: family.profileListPath)
        return Result {
            do {
                return try family.parseProfiles(Data(contentsOf: url))
            } catch CocoaError.fileReadNoSuchFile {
                return [] // Installed but never opened.
            }
        }
    }
}

enum AppIcon {
    /// Renders the icon once at picker size so showing it later costs nothing.
    static func load(for appURL: URL, size: CGFloat = 32) -> NSImage {
        let icon = NSWorkspace.shared.icon(forFile: appURL.path(percentEncoded: false))
        let pixels = Int(size * 2)
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) else { return icon }

        let bounds = NSRect(x: 0, y: 0, width: size, height: size)
        bitmap.size = bounds.size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        icon.draw(in: bounds)
        NSGraphicsContext.restoreGraphicsState()

        let image = NSImage(size: bounds.size)
        image.addRepresentation(bitmap)
        return image
    }
}
