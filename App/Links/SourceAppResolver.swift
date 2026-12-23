import AppKit
import Darwin
import LianaKit

/// Works out which app a link was clicked in.
@MainActor
struct SourceAppResolver {
    let activeApp: ActiveAppTracker

    /// Links may be sent by a helper or a command such as `open`, so this looks for the app that owns
    /// the sending process. When there is none, the app the user was just in is the best answer.
    func source(of event: NSAppleEventDescriptor?) -> SourceApp? {
        let senderID = event?.attributeDescriptor(forKeyword: AEKeyword(keySenderPIDAttr))?.int32Value
        if let senderID, let app = Self.owningApp(of: senderID) { return app }
        return activeApp.lastActiveApp.flatMap(Self.sourceApp)
    }

    private static func owningApp(of processID: pid_t) -> SourceApp? {
        var current = processID
        for _ in 0..<16 where current > 1 {
            if let path = executablePath(of: current), let app = outermostApp(containing: path) { return app }
            guard let parent = parentID(of: current) else { return nil }
            current = parent
        }
        return nil
    }

    /// `/Applications/Slack.app/Contents/Frameworks/Slack Helper.app/…` belongs to Slack.
    private static func outermostApp(containing path: String) -> SourceApp? {
        guard let range = path.range(of: ".app/") else { return nil }
        let appPath = String(path[..<range.lowerBound]) + ".app"
        guard appPath != Bundle.main.bundlePath,
              let id = Bundle(path: appPath)?.bundleIdentifier
        else { return nil }
        return SourceApp(id: id, name: AppName.name(at: URL(filePath: appPath)))
    }

    private static func sourceApp(_ app: NSRunningApplication) -> SourceApp? {
        guard let id = app.bundleIdentifier else { return nil }
        return SourceApp(id: id, name: app.localizedName ?? id)
    }

    private static func executablePath(of processID: pid_t) -> String? {
        var buffer = [UInt8](repeating: 0, count: 4 * Int(MAXPATHLEN))
        let length = proc_pidpath(processID, &buffer, UInt32(buffer.count))
        return length > 0 ? String(decoding: buffer.prefix(Int(length)), as: UTF8.self) : nil
    }

    /// Uses the short info flavor, which also works for root-owned parents such as `login`.
    private static func parentID(of processID: pid_t) -> pid_t? {
        var info = proc_bsdshortinfo()
        let size = Int32(MemoryLayout<proc_bsdshortinfo>.size)
        guard proc_pidinfo(processID, PROC_PIDT_SHORTBSDINFO, 0, &info, size) == size else { return nil }
        return pid_t(info.pbsi_ppid)
    }
}

enum AppName {
    static func name(at url: URL) -> String {
        let name = FileManager.default.displayName(atPath: url.path(percentEncoded: false))
        return name.hasSuffix(".app") ? String(name.dropLast(4)) : name
    }
}
