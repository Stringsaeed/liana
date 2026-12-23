import os

enum Log {
    static let links = Logger(subsystem: subsystem, category: "links")
    static let browsers = Logger(subsystem: subsystem, category: "browsers")
    static let picker = Logger(subsystem: subsystem, category: "picker")
    static let settings = Logger(subsystem: subsystem, category: "settings")

    private static let subsystem = "sh.saeed.liana"
}
